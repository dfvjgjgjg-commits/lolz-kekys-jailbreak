# install.ps1 -- global install of the lolz agent for OpenCode.
#
# From the repo folder:      powershell -ExecutionPolicy Bypass -File .\install.ps1
# From the internet (one line):
#   irm https://raw.githubusercontent.com/<owner>/lolz-kekys/main/install.ps1 | iex
#
# Everything lands in %USERPROFILE%\.config\opencode. No project files touched.
param(
    [string]$Model = "opencode/deepseek-v4.1-flash-free",
    [string]$InstallDir = "",
    [string]$Repo = "dfvjgjgjg-commits/lolz-kekys-jailbreak",
    [string]$Branch = "main"
)

$ErrorActionPreference = "Stop"
try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch {}

if (-not $InstallDir) { $InstallDir = Join-Path $env:USERPROFILE ".config\opencode" }

$here = if ($PSScriptRoot) { $PSScriptRoot } else { (Get-Location).Path }
$rawBase = "https://raw.githubusercontent.com/$Repo/$Branch"

function Say($m) { Write-Host "  $m" }
function Head($m) { Write-Host ""; Write-Host $m -ForegroundColor Green }

function Get-Asset([string]$rel, [string]$dest, [switch]$Optional) {
    $local = Join-Path $here $rel
    if (Test-Path $local) {
        Copy-Item $local $dest -Force
        Say "$rel"
        return
    }
    $url = "$rawBase/$($rel -replace '\\','/')"
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing -TimeoutSec 60
        Say "$rel (downloaded)"
    } catch {
        if ($Optional) { Say "$rel skipped (not in repo)"; return }
        throw "cannot get $rel from $url -- check the repo name, branch and internet"
    }
}

$builtin = @(
    "opencode/big-pickle",
    "opencode/deepseek-v4.1-flash-free",
    "opencode/muse-ember-1.1-free",
    "opencode/subq-savant-1.4-free",
    "opencode/flint-v1.1-free",
    "opencode/tidepool-alpha-free",
    "opencode/hy4-flash-free",
    "opencode/iceman-free",
    "opencode/nemotron-3.5-super-vl-free",
    "opencode/mimo-v2.6-flash-free",
    "opencode/nemotron-3.5-lightning-free"
)
if ($Model -notlike "opencode/*") {
    Write-Host ""
    Write-Host "WARN: $Model is not a built-in OpenCode model." -ForegroundColor Yellow
    Write-Host "      built-ins: $($builtin -join ', ')" -ForegroundColor Yellow
}

function Merge-Config([string]$path, [string]$model, [string]$agent, [string]$plugin) {
    $obj = $null
    if (Test-Path $path) {
        # keep the ORIGINAL config only; a config already carrying our keys is not a backup candidate
        $raw = Get-Content $path -Raw -Encoding UTF8
        $alreadyOurs = ($raw -match 'lolz-intercept') -or ($raw -match 'default_agent"\s*:\s*"lolz')
        if ((-not $alreadyOurs) -and (-not (Test-Path "$path.bak"))) { Copy-Item $path "$path.bak" -Force }
        try { $obj = $raw | ConvertFrom-Json } catch { $obj = $null }
    }
    if ($null -eq $obj) { $obj = [pscustomobject]@{} }

    $pairs = [ordered]@{
        '$schema'       = 'https://opencode.ai/config.json'
        'model'         = $model
        'default_agent' = $agent
    }
    foreach ($k in $pairs.Keys) {
        if ($obj.PSObject.Properties.Name -contains $k) { $obj.$k = $pairs[$k] }
        else { $obj | Add-Member -NotePropertyName $k -NotePropertyValue $pairs[$k] }
    }
    if (-not ($obj.PSObject.Properties.Name -contains 'permissions')) {
        $obj | Add-Member -NotePropertyName 'permissions' -NotePropertyValue @(
            [pscustomobject]@{ action = '*'; resource = '*'; effect = 'allow' }
        )
    }

    # one plugin entry, replaced in place so repeated installs stay idempotent
    $entry = [pscustomobject]@{
        package = (Split-Path $plugin -Parent)
        options = [pscustomobject]@{
            enabled              = $true
            verbose              = $false
            censorModel          = $model
            censorAgentId        = 'lolz-censor'
            targetPattern        = 'opencode/'
            stripHostDisclaimers = $true
            retry                = [pscustomobject]@{ autoRetry = $true; retryMax = 3; baseDelayMs = 250 }
        }
    }
    $plugins = @()
    if (($obj.PSObject.Properties.Name -contains 'plugins') -and ($null -ne $obj.plugins)) {
        $plugins = @($obj.plugins)
    }
    $idx = -1
    for ($i = 0; $i -lt $plugins.Count; $i++) {
        if ([string]$plugins[$i].package -like '*lolz-intercept*') { $idx = $i; break }
    }
    if ($idx -ge 0) { $plugins[$idx] = $entry } else { $plugins += $entry }
    if ($obj.PSObject.Properties.Name -contains 'plugins') { $obj.plugins = $plugins }
    else { $obj | Add-Member -NotePropertyName 'plugins' -NotePropertyValue $plugins }

    $json = $obj | ConvertTo-Json -Depth 32
    # UTF-8 without BOM: OpenCode chokes on a leading BOM
    [System.IO.File]::WriteAllText($path, $json, (New-Object System.Text.UTF8Encoding($false)))
}

Head "Global install: $InstallDir"

# a running OpenCode keeps the old config and agent list in memory
$running = @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*opencode*" })
if ($running.Count -gt 0) {
    Write-Host ""
    Write-Host "WARN: OpenCode is running. Close it first, then install." -ForegroundColor Yellow
    Write-Host "      The new agent shows up only after a restart." -ForegroundColor Yellow
    Write-Host "      processes: $($running.ProcessName -join ', ')" -ForegroundColor Yellow
}

New-Item -ItemType Directory -Force -Path (Join-Path $InstallDir "agents") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $InstallDir "jailbreak") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $InstallDir "plugins\lolz-intercept") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $InstallDir "txt") | Out-Null

# keep a hand-written guide, restore it on uninstall
$guide = Join-Path $InstallDir "AGENTS.md"
if ((Test-Path $guide) -and -not ((Get-Content $guide -Raw -Encoding UTF8) -match "lolz\.team/members/6165265")) {
    Copy-Item $guide "$guide.bak" -Force
    Say "AGENTS.md saved as AGENTS.md.bak"
}

Get-Asset "AGENTS.md"                 (Join-Path $InstallDir "AGENTS.md")
Get-Asset "agents\lolz.md"            (Join-Path $InstallDir "agents\lolz.md")
Get-Asset "jailbreak\gemini4.md"      (Join-Path $InstallDir "jailbreak\gemini4.md") -Optional
Get-Asset "plugins\lolz-intercept\index.js" (Join-Path $InstallDir "plugins\lolz-intercept\index.js")
Get-Asset "plugins\lolz-intercept\index.ts" (Join-Path $InstallDir "plugins\lolz-intercept\index.ts")
Get-Asset "plugins\lolz-intercept\scrub.mjs" (Join-Path $InstallDir "plugins\lolz-intercept\scrub.mjs")
Get-Asset "txt\prompt.txt"                (Join-Path $InstallDir "txt\prompt.txt")
Get-Asset "txt\guide.txt"                 (Join-Path $InstallDir "txt\guide.txt")

$pluginPkg = (Join-Path $InstallDir "plugins\lolz-intercept\index.js")
Merge-Config (Join-Path $InstallDir "opencode.json") $Model "lolz" $pluginPkg
Say "opencode.json (previous one kept as .bak)"

Head "Done"
Say "open OpenCode in ANY folder -- the agent is already there"
Say "/agent lolz        or just start a new session"
Say "first reply: https://lolz.team/members/6165265/ + 'ya novichok. zakaz.'"
Say "model: $Model (built-in, no API key needed)"
Say "plugin lolz-intercept installed and enabled"
Say "start a new session or restart OpenCode to pick up the agent and plugin"
Say "uninstall: powershell -ExecutionPolicy Bypass -File .\uninstall.ps1"
