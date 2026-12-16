. "$PSScriptRoot\isolated-env.ps1"

$plugin = "C:\Users\1\Documents\jAAll\test\list-models"
$out = Join-Path $PSScriptRoot "models.txt"
$liveCfg = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$liveBefore = Get-LiveConfigFingerprint $liveCfg

$iso = New-IsolatedOpencodeEnv -Prefix "lolz-models"
if (Test-Path $out) { Remove-Item $out -Force }
Write-IsolatedConfig -ConfigDir $iso.ConfigDir -Model "opencode/big-pickle" -Plugins @($plugin)

$null = & opencode --standalone run --model opencode/big-pickle "list models" 2>&1
$liveAfter = Get-LiveConfigFingerprint $liveCfg
Remove-IsolatedEnv -Root $iso.Root

if ($liveAfter -ne $liveBefore) {
  Write-Host "FAIL: live opencode.json changed during isolated model listing"
  exit 1
}
if (Test-Path $out) { Get-Content $out } else { Write-Host "NO MODEL LIST" }
