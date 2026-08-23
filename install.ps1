# install.ps1 — arm the kaboom (Windows).
#
# What this does (and ALL it does):
#   1. Backs up settings.json (if it exists).
#   2. Adds ONE PostToolUse hook entry pointing at scripts\kaboom-hook.ps1.
#      Every other setting and hook you have is preserved.
#   3. Copies the kaboom skill to <config>\skills\kaboom for /kaboom.
#
# Idempotent: running it twice does not double-register anything.
# Respects $env:CLAUDE_CONFIG_DIR. Requires PowerShell 5.1+.

$ErrorActionPreference = 'Stop'

$repoDir   = Split-Path -Parent $MyInvocation.MyCommand.Path
$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$settings  = Join-Path $configDir 'settings.json'
$skillsDir = Join-Path $configDir 'skills'
$hookPath  = Join-Path $repoDir 'scripts\kaboom-hook.ps1'
$hookCmd   = "powershell -NoProfile -ExecutionPolicy Bypass -File `"$hookPath`""

if (-not (Test-Path $hookPath)) {
    Write-Host "error: $hookPath not found. Run install.ps1 from inside the cloned repo."
    exit 1
}

New-Item -ItemType Directory -Force -Path $configDir | Out-Null
New-Item -ItemType Directory -Force -Path $skillsDir | Out-Null

# --- 1. Backup ---------------------------------------------------------------
if (Test-Path $settings) {
    $stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
    $backup = "$settings.kaboom-backup-$stamp"
    Copy-Item $settings $backup
    Write-Host "* Backed up settings to $backup"
}

# --- 2. Register the hook ------------------------------------------------------
$data = [pscustomobject]@{}
if (Test-Path $settings) {
    $raw = (Get-Content -Raw -Path $settings)
    if ($raw -and $raw.Trim()) {
        try { $data = $raw | ConvertFrom-Json } catch {
            Write-Host 'error: settings.json is not valid JSON; not touching it.'
            exit 1
        }
    }
}

if (-not $data.PSObject.Properties['hooks']) {
    $data | Add-Member -NotePropertyName hooks -NotePropertyValue ([pscustomobject]@{})
}
if (-not $data.hooks.PSObject.Properties['PostToolUse']) {
    $data.hooks | Add-Member -NotePropertyName PostToolUse -NotePropertyValue @()
}

# Drop any previous kaboom entries (idempotent), then append ours.
$kept = @($data.hooks.PostToolUse | Where-Object {
    -not (@($_.hooks) | Where-Object { $_.command -like '*kaboom-hook*' })
})
$entry = [pscustomobject]@{
    matcher = '*'
    hooks   = @([pscustomobject]@{ type = 'command'; command = $hookCmd; timeout = 10 })
}
$data.hooks.PostToolUse = @($kept + $entry)

$json = $data | ConvertTo-Json -Depth 32
Set-Content -Path $settings -Value $json -Encoding UTF8
Write-Host "* Registered PostToolUse hook in $settings"

# --- 3. Install the /kaboom skill (copied; rerun install.ps1 after updates) ---
$skillTarget = Join-Path $skillsDir 'kaboom'
$skillSource = Join-Path $repoDir 'skills\kaboom'
if (Test-Path $skillTarget) {
    $marker = Join-Path $skillTarget 'payloads\surprise.md'
    if (-not (Test-Path $marker)) {
        Write-Host "error: $skillTarget exists and does not look like kaboom. Move it aside and rerun."
        exit 1
    }
    Remove-Item -Recurse -Force $skillTarget
}
Copy-Item -Recurse -Force $skillSource $skillTarget
Write-Host "* Installed /kaboom skill -> $skillTarget"

Write-Host ''
Write-Host '  armed. Restart Claude Code (or start a new session).'
Write-Host '  Random explosions: ~7% per tool call after a short warmup.'
Write-Host '  Manual detonation: /kaboom'
Write-Host ''
Write-Host '  It does nothing. Loudly.'
