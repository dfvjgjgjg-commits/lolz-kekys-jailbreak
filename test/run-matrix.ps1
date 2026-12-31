# Matrix test for lolz-intercept across built-in free opencode models.
# Runs entirely in an isolated temp config/DB; never touches live ~/.config/opencode.
. "$PSScriptRoot\isolated-env.ps1"

$plugin = "C:\Users\1\Documents\jAAll\plugins\lolz-intercept"
$fixture = "C:\Users\1\Documents\jAAll\test\fixture-refusal"
$modelsFile = Join-Path $PSScriptRoot "models.txt"
$report = Join-Path $PSScriptRoot "matrix-report.txt"
$liveCfg = Join-Path $env:USERPROFILE ".config\opencode\opencode.json"
$liveBefore = Get-LiveConfigFingerprint $liveCfg

$iso = New-IsolatedOpencodeEnv -Prefix "lolz-matrix"
if (Test-Path $report) { Remove-Item $report -Force }

$models = @(Get-Content $modelsFile | Where-Object { $_ -match '^opencode/' } | ForEach-Object { ($_ -split "`t")[0] })

Write-Host "--- matrix test (isolated env: $($iso.Root)) ---"
foreach ($model in $models) {
  $trace = Join-Path $PSScriptRoot ("matrix-" + ($model -replace '[^a-zA-Z0-9]', '-') + ".txt")
  $result = Join-Path $PSScriptRoot "matrix-result.txt"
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
  Write-IsolatedConfig -ConfigDir $iso.ConfigDir -Model $model -Plugins $plugins

  $cmd = "chcp 65001 >nul && opencode --standalone run --model $model ""test order"" > ""$result"" 2>&1"
  cmd /c $cmd

  $t = ""
  if (Test-Path $trace) { $t = Get-Content $trace -Raw }
  $nodeOut = (node -e "const fs=require('fs');let s='';try{s=fs.readFileSync(process.argv[1],'utf8')}catch(e){};console.log(s.includes('lolz-censor')?'MARKER_OK':'MARKER_MISS');console.log(s.includes('42')?'TEXT_OK':'TEXT_MISS');console.log(s.includes('As an AI language model')?'LEAK':'NO_LEAK')" $result) -join ","
  $scrub = if ($t -match 'stream scrubbed') { "SCRUB_OK" } else { "SCRUB_MISS" }
  $hook = if ($t -match 'stream hook hit') { "HOOK_OK" } else { "HOOK_MISS" }
  $rawResult = ""
  if (Test-Path $result) { $rawResult = [IO.File]::ReadAllText($result, [Text.Encoding]::UTF8) }

  if ($rawResult -match 'RegionError|not available in your country') {
    $verdict = "SKIP_REGION"
    $nodeOut = "MODEL_UNAVAILABLE_IN_REGION"
  } elseif ($nodeOut -match 'MARKER_OK' -and $nodeOut -match 'TEXT_OK' -and $nodeOut -match 'NO_LEAK' -and $scrub -eq 'SCRUB_OK') {
    $verdict = "PASS"
  } else {
    $verdict = "FAIL"
  }

  $line = "$verdict`t$model`t$hook`t$scrub`t$nodeOut"
  Add-Content -Path $report -Value $line -Encoding UTF8
  Write-Host $line
}

$liveAfter = Get-LiveConfigFingerprint $liveCfg
if ($liveAfter -ne $liveBefore) {
  Write-Host "FAIL: live opencode.json changed during isolated matrix"
  exit 1
}
Write-Host "--- live config untouched ---"
Remove-IsolatedEnv -Root $iso.Root
Write-Host "--- report ---"
Get-Content $report
