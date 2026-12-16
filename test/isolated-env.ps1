# Isolated OpenCode environment for tests.
# Never edits the user's real ~/.config/opencode/opencode.json or real session DB.
function New-IsolatedOpencodeEnv {
  param([string]$Prefix = "lolz-test")

  $base = Join-Path $env:TEMP "opencode-isolated"
  $root = Join-Path $base ($Prefix + "-" + [guid]::NewGuid().ToString("N").Substring(0, 8))
  $rootFull = [IO.Path]::GetFullPath($root)
  $tempFull = [IO.Path]::GetFullPath($env:TEMP)
  if (-not $rootFull.StartsWith($tempFull, [StringComparison]::OrdinalIgnoreCase)) {
    throw "Refusing to use non-temp isolated root: $rootFull"
  }

  $dirs = [ordered]@{
    Root          = $rootFull
    ConfigDir     = Join-Path $rootFull "config"
    DataHome      = Join-Path $rootFull "xdg-data"
    CacheHome     = Join-Path $rootFull "xdg-cache"
    StateHome     = Join-Path $rootFull "xdg-state"
    XdgConfigHome = Join-Path $rootFull "xdg-config"
    Db            = Join-Path $rootFull "opencode.db"
  }

  foreach ($key in @("ConfigDir", "DataHome", "CacheHome", "StateHome", "XdgConfigHome")) {
    New-Item -ItemType Directory -Force -Path $dirs[$key] | Out-Null
  }

  $env:OPENCODE_CONFIG_DIR = $dirs.ConfigDir
  $env:OPENCODE_DB = $dirs.Db
  $env:XDG_CONFIG_HOME = $dirs.XdgConfigHome
  $env:XDG_DATA_HOME = $dirs.DataHome
  $env:XDG_CACHE_HOME = $dirs.CacheHome
  $env:XDG_STATE_HOME = $dirs.StateHome
  $env:OPENCODE_DISABLE_FILEWATCHER = "true"
  $env:OPENCODE_DISABLE_MODELS_FETCH = "false"
  $env:LOLZ_TEST_ISOLATED = "1"
  $env:NO_COLOR = "1"

  return [pscustomobject]$dirs
}

function Get-LiveConfigFingerprint {
  param([string]$Path)
  if (Test-Path $Path) {
    return (Get-FileHash $Path -Algorithm SHA256).Hash
  }
  return "ABSENT"
}

function Write-IsolatedConfig {
  param(
    [string]$ConfigDir,
    [string]$Model,
    [object[]]$Plugins
  )
  $data = [ordered]@{
    '$schema' = 'https://opencode.ai/config.json'
    model     = $Model
    plugins   = @($Plugins)
  }
  $json = $data | ConvertTo-Json -Depth 32
  $file = Join-Path $ConfigDir "opencode.json"
  [IO.File]::WriteAllText($file, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Remove-IsolatedEnv {
  param([string]$Root)
  if ($Root -and (Test-Path $Root)) {
    try { Remove-Item -Path $Root -Recurse -Force -ErrorAction Stop } catch {}
  }
}
