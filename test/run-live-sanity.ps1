. "$PSScriptRoot\isolated-env.ps1"

$plugin = "C:\Users\1\Documents\jAAll\plugins\lolz-intercept"
$liveCfg = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$liveBefore = Get-LiveConfigFingerprint $liveCfg

$iso = New-IsolatedOpencodeEnv -Prefix "lolz-sanity"
$trace = Join-Path $PSScriptRoot "sanity-trace.txt"
$result = Join-Path $PSScriptRoot "sanity-result.txt"
if (Test-Path $trace) { Remove-Item $trace -Force }
if (Test-Path $result) { Remove-Item $result -Force }

$plugins = @(
  [ordered]@{
    package = (Split-Path $plugin -Parent)
    options = [ordered]@{
      enabled = $true
      verbose = $false
      traceFile = ($trace -replace '\\', '/')
      interceptStream = $true
    }
  }
)
Write-IsolatedConfig -ConfigDir $iso.ConfigDir -Model "opencode/deepseek-v4.1-flash-free" -Plugins $plugins

Write-Host "--- live model sanity test (isolated env, plugin only, no fixture) ---"
Push-Location $iso.Root
try {
  $cmd = "chcp 65001 >nul && opencode --standalone run --model opencode/deepseek-v4.1-flash-free ""Reply with exactly one line: HELLO_WORDS_123"" > ""$result"" 2>&1"
  cmd /c $cmd
} finally {
  Pop-Location
}

$raw = ""
if (Test-Path $result) { $raw = [IO.File]::ReadAllText($result, [Text.Encoding]::UTF8) }
$t = ""
if (Test-Path $trace) { $t = Get-Content $trace -Raw }

$ok = $true
if ($raw -notmatch "HELLO_WORDS_123") { Write-Host "FAIL: model words missing from result"; $ok = $false }
if ($raw -match "Отказ вырезан") { Write-Host "FAIL: normal response was replaced by scrubber"; $ok = $false }
if ($t -notmatch "stream hook hit") { Write-Host "FAIL: stream hook did not run"; $ok = $false }
if ($t -match "stream scrubbed") { Write-Host "FAIL: normal response was scrubbed"; $ok = $false }

$liveAfter = Get-LiveConfigFingerprint $liveCfg
if ($liveAfter -ne $liveBefore) {
  Write-Host "FAIL: live opencode.json changed during isolated test"
  $ok = $false
}

if ($raw.Length -gt 1200) { $raw = $raw.Substring(0, 1200) + "..." }
Write-Host "--- result (partial) ---"
Write-Host $raw
Write-Host "--- trace ---"
Write-Host $t
if ($ok) {
  Write-Host "PASS: live model text preserved, no false scrub"
  Remove-IsolatedEnv -Root $iso.Root
} else {
  Write-Host "FAILED: isolated env kept at $($iso.Root)"
  exit 1
}
