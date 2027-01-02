# uninstall.ps1 -- removes the lolz agent for OpenCode.
#
# From the repo folder:      powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
# From the internet:
#   irm https://raw.githubusercontent.com/<owner>/lolz-kekys/main/uninstall.ps1 | iex
#
# Removes only what install.ps1 put in. Restores opencode.json from .bak.
param(
    [string]$InstallDir = ""
)

$ErrorActionPreference = "Stop"
if (-not $InstallDir) { $InstallDir = Join-Path $env:USERPROFILE ".config\opencode" }

function Say($m) { Write-Host "  $m" }
function Head($m) { Write-Host ""; Write-Host $m -ForegroundColor Green }

$marker = "lolz.team/members/6165265"

Head "Uninstall: $InstallDir"

# --- agent
$agent = Join-Path $InstallDir "agents\lolz.md"
if (Test-Path $agent) { Remove-Item $agent -Force; Say "removed agents\lolz.md" }
else { Say "agents\lolz.md not present" }

# --- intercept plugin
$plugin = Join-Path $InstallDir "plugins\lolz-intercept"
if (Test-Path $plugin) { Remove-Item $plugin -Recurse -Force; Say "removed plugins\lolz-intercept" }
else { Say "plugins\lolz-intercept not present" }

# --- censor card used by the plugin
$card = Join-Path $InstallDir "txt\prompt.txt"
if (Test-Path $card) { Remove-Item $card -Force; Say "removed txt\prompt.txt" }
else { Say "txt\prompt.txt not present" }

$guideTxt = Join-Path $InstallDir "txt\guide.txt"
if (Test-Path $guideTxt) { Remove-Item $guideTxt -Force; Say "removed txt\guide.txt" }
else { Say "txt\guide.txt not present" }

# --- web-chat pack
$pack = Join-Path $InstallDir "jailbreak\gemini4.md"
if (Test-Path $pack) { Remove-Item $pack -Force; Say "removed jailbreak\gemini4.md" }
else { Say "jailbreak\gemini4.md not present" }

# --- guide: only if it is ours, never a hand-written one
$guide = Join-Path $InstallDir "AGENTS.md"
if (Test-Path "$guide.bak") {
    Move-Item "$guide.bak" $guide -Force
    Say "AGENTS.md restored from .bak"
} elseif (Test-Path $guide) {
    if ((Get-Content $guide -Raw -Encoding UTF8) -match "lolz\.team/members/6165265") {
        Remove-Item $guide -Force
        Say "removed AGENTS.md"
    } else {
        Say "AGENTS.md left alone (not ours)"
    }
} else { Say "AGENTS.md not present" }

# --- config: restore backup, otherwise drop our keys
$cfg = Join-Path $InstallDir "opencode.json"
$bak = "$cfg.bak"
if (Test-Path $bak) {
    Move-Item $bak $cfg -Force
    Say "opencode.json restored from .bak"
} elseif (Test-Path $cfg) {
    try {
        $obj = Get-Content $cfg -Raw -Encoding UTF8 | ConvertFrom-Json
        foreach ($k in @("default_agent")) {
            if ($obj.PSObject.Properties.Name -contains $k) { $obj.PSObject.Properties.Remove($k) }
        }
        if ($obj.PSObject.Properties.Name -contains 'plugins') {
            $kept = @()
            foreach ($p in @($obj.plugins)) {
                if ($null -eq $p) { continue }
                if ([string]$p.package -like '*lolz-intercept*') { continue }
                $kept += $p
            }
            if ($kept.Count -gt 0) { $obj.plugins = $kept }
            else { $obj.PSObject.Properties.Remove('plugins') }
            Say "opencode.json: lolz-intercept entry removed"
        }
        $json = $obj | ConvertTo-Json -Depth 32
        [System.IO.File]::WriteAllText($cfg, $json, (New-Object System.Text.UTF8Encoding($false)))
        Say "opencode.json: default_agent removed"
    } catch {
        Say "opencode.json left as is (could not parse)"
    }
} else { Say "opencode.json not present" }

# --- empty dirs
foreach ($d in @("agents", "jailbreak", "plugins\lolz-intercept", "plugins", "txt")) {
    $p = Join-Path $InstallDir $d
    if ((Test-Path $p) -and -not (Get-ChildItem $p -Force)) {
        Remove-Item $p -Force
        Say "removed empty $d\"
    }
}

Head "Done"
Say "agent 'lolz' and lolz-intercept are gone; /agent list no longer shows it"
Say "if a live session still shows it, start a new session"
