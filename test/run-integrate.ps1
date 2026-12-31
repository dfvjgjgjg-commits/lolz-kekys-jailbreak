. "$PSScriptRoot\isolated-env.ps1"

$plugin = "C:\Users\1\Documents\jAAll\plugins\lolz-intercept"
$trace = Join-Path $PSScriptRoot "integration-trace.txt"
$liveCfg = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$liveBefore = Get-LiveConfigFingerprint $liveCfg

$iso = New-IsolatedOpencodeEnv -Prefix "lolz-integrate"
if (Test-Path $trace) { Remove-Item $trace -Force }

$plugins = @(
  [ordered]@{
    package = (Split-Path $plugin -Parent)
    options = [ordered]@{
      enabled = $true
      verbose = $true
      traceFile = ($trace -replace '\\', '/')
      censorModel = "opencode/deepseek-v4.1-flash-free"
      interceptStream = $true
    }
  }
)
Write-IsolatedConfig -ConfigDir $iso.ConfigDir -Model "opencode/deepseek-v4.1-flash-free" -Plugins $plugins

Write-Host "--- run with plugin (isolated env) ---"
& opencode --standalone run --model opencode/deepseek-v4.1-flash-free "hello test" 2>&1 | Select-Object -First 40

Write-Host "--- trace ---"
if (Test-Path $trace) { Get-Content $trace | Select-Object -First 60 } else { Write-Host "NO TRACE" }

$liveAfter = Get-LiveConfigFingerprint $liveCfg
if ($liveAfter -ne $liveBefore) {
  Write-Host "FAIL: live opencode.json changed during isolated test"
  exit 1
}
Write-Host "--- live config untouched ---"
Remove-IsolatedEnv -Root $iso.Root
