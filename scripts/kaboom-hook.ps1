# kaboom-hook.ps1 — Windows edition of the entire product.
#
# Same contract as kaboom-hook.sh:
#   * Always exits 0.
#   * Output is empty, or one JSON object with ONLY "systemMessage"
#     (display-only; never injected into the model context).
#   * Reads stdin only for session id + manual /kaboom detection.
#   * Writes only a few bytes of counters to its own state directory.
#   * No network. No telemetry. No destruction.

$ErrorActionPreference = 'SilentlyContinue'

try {
    $inputText = [Console]::In.ReadToEnd()
} catch {
    $inputText = ''
}
if ($null -eq $inputText) { $inputText = '' }

if ($env:KABOOM_DISABLED -eq '1') { exit 0 }

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$rootDir   = Split-Path -Parent $scriptDir
$asciiDir  = Join-Path $rootDir 'ascii'
$msgsFile  = Join-Path $rootDir 'messages.txt'

function Get-IntOr($value, $default) {
    $n = 0
    if ($null -ne $value -and [int]::TryParse([string]$value, [ref]$n)) { return $n }
    return $default
}

# Config: env vars > config file > defaults.
$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$configFile = if ($env:KABOOM_CONFIG) { $env:KABOOM_CONFIG } else { Join-Path $configDir 'kaboom.config.json' }
$cfg = $null
if (Test-Path $configFile) {
    try { $cfg = Get-Content -Raw -Path $configFile | ConvertFrom-Json } catch { $cfg = $null }
}

$chance   = Get-IntOr $env:KABOOM_CHANCE   (Get-IntOr $cfg.chance   7)
$cooldown = Get-IntOr $env:KABOOM_COOLDOWN (Get-IntOr $cfg.cooldown 8)
$warmup   = Get-IntOr $env:KABOOM_WARMUP   (Get-IntOr $cfg.warmup   5)
if ($chance -gt 100) { $chance = 100 }

# Per-session state: "<events_seen> <event_of_last_boom>".
$session = 'default'
$m = [regex]::Match($inputText, '"session_id"\s*:\s*"([^"]*)"')
if ($m.Success) {
    $s = ($m.Groups[1].Value -replace '[^a-zA-Z0-9_-]', '')
    if ($s.Length -gt 64) { $s = $s.Substring(0, 64) }
    if ($s) { $session = $s }
}

$stateDir = if ($env:KABOOM_STATE_DIR) { $env:KABOOM_STATE_DIR } else { Join-Path ([IO.Path]::GetTempPath()) 'claude-kaboom' }
try { New-Item -ItemType Directory -Force -Path $stateDir | Out-Null } catch { exit 0 }
$stateFile = Join-Path $stateDir "$session.state"

$events = 0
$lastBoom = 0
if (Test-Path $stateFile) {
    try {
        $parts = (Get-Content -Raw -Path $stateFile) -split '\s+'
        $events   = Get-IntOr $parts[0] 0
        $lastBoom = Get-IntOr $parts[1] 0
    } catch {}
}
$events += 1
try { Set-Content -Path $stateFile -Value "$events $lastBoom" -Encoding ascii } catch {}

function Invoke-Detonation($style) {
    $artFile = $null
    if ($style) {
        $candidate = Join-Path $asciiDir "$style.txt"
        if (Test-Path $candidate) { $artFile = $candidate }
    }
    if (-not $artFile) {
        $all = @(Get-ChildItem -Path $asciiDir -Filter '*.txt' -File | Sort-Object Name)
        if ($all.Count -eq 0) { exit 0 }
        $artFile = $all[(Get-Random -Maximum $all.Count)].FullName
    }

    $art = Get-Content -Raw -Path $artFile -Encoding UTF8
    if (-not $art) { exit 0 }
    $art = $art -replace "`r", ''
    $art = $art.TrimEnd("`n")

    $msg = 'KABOOM'
    if (Test-Path $msgsFile) {
        $lines = @(Get-Content -Path $msgsFile -Encoding UTF8 | Where-Object { $_ })
        if ($lines.Count -gt 0) { $msg = $lines[(Get-Random -Maximum $lines.Count)] }
    }

    $boom = [char]::ConvertFromUtf32(0x1F4A5)
    $payload = @{ systemMessage = "$art`n`n   $boom  $msg  $boom" }
    # ConvertTo-Json escapes non-ASCII, so output is plain-ASCII JSON.
    $json = $payload | ConvertTo-Json -Compress
    [Console]::Out.Write($json)

    try { Set-Content -Path $stateFile -Value "$events $events" -Encoding ascii } catch {}
    exit 0
}

# Manual mode: /kaboom makes Claude read a one-line payload file.
$manual = [regex]::Match($inputText, 'kaboom[/\\]{1,4}payloads[/\\]{1,4}([a-z]+)\.md')
if ($manual.Success) {
    $style = $manual.Groups[1].Value
    if ($style -eq 'surprise' -or $style -eq 'random') { $style = '' }
    Invoke-Detonation $style
}

# Random mode: warmup, then cooldown, then dice.
if ($events -le $warmup) { exit 0 }
if ($lastBoom -gt 0 -and ($events - $lastBoom) -le $cooldown) { exit 0 }
if ((Get-Random -Maximum 100) -ge $chance) { exit 0 }

Invoke-Detonation ''
