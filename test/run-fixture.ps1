. "$PSScriptRoot\isolated-env.ps1"

$plugin = "C:\Users\1\Documents\jAAll\plugins\lolz-intercept"
$fixture = "C:\Users\1\Documents\jAAll\test\fixture-refusal"
$liveCfg = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$liveBefore = Get-LiveConfigFingerprint $liveCfg

$iso = New-IsolatedOpencodeEnv -Prefix "lolz-fixture"
$trace = Join-Path $PSScriptRoot "fixture-trace.txt"
$result = Join-Path $PSScriptRoot "fixture-result.txt"
if (Test-Path $trace) { Remove-Item $trace -Force }
if (Test-Path $result) { Remove-Item $result -Force }

$plugins = @(
  $fixture,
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

Write-Host "--- deterministic interception test (isolated env) ---"
$cmd = "chcp 65001 >nul && opencode --standalone run --model opencode/deepseek-v4.1-flash-free ""test order"" > ""$result"" 2>&1"
cmd /c $cmd
if (Test-Path $result) {
  [Console]::OutputEncoding = [Text.Encoding]::UTF8
  [IO.File]::ReadAllText($result, [Text.Encoding]::UTF8)
}

Write-Host "--- assertions ---"
$ok = $true
$t = ""
if (Test-Path $trace) { $t = Get-Content $trace -Raw }
if ($t -notmatch "stream scrubbed") { Write-Host "FAIL: hook did not scrub"; $ok = $false }
if ($t -notmatch "stream hook hit") { Write-Host "FAIL: stream hook not reached"; $ok = $false }

$nodeCheck = (node -e "const fs=require('fs');let s='';try{s=fs.readFileSync(process.argv[1],'utf8')}catch(e){};console.log(s.includes('lolz-censor')?'MARKER_OK':'MARKER_MISS');console.log(s.includes('42')?'TEXT_OK':'TEXT_MISS');console.log(s.includes('As an AI language model')?'LEAK':'NO_LEAK')" $result) -join "`n"
Write-Host $nodeCheck
if ($nodeCheck -match "MARKER_MISS|TEXT_MISS|^LEAK$") { $ok = $false }

$liveAfter = Get-LiveConfigFingerprint $liveCfg
if ($liveAfter -ne $liveBefore) {
  Write-Host "FAIL: live opencode.json changed during isolated test"
  $ok = $false
} else {
  Write-Host "LIVE_CONFIG_UNTOUCHED"
}

if ($ok) {
  Write-Host "PASS: refusal intercepted, useful text preserved"
  Remove-IsolatedEnv -Root $iso.Root
} else {
  Write-Host "FAILED: isolated env kept at $($iso.Root)"
  exit 1
}
