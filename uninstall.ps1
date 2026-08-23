# uninstall.ps1 — disarm the kaboom (Windows).
#
# Removes ONLY what install.ps1 added: the kaboom hook entry, the copied
# skill folder, and kaboom's tiny counter files. Everything else in your
# settings (other hooks included) is preserved. Backups are left in place.

$ErrorActionPreference = 'Stop'

$configDir = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$settings  = Join-Path $configDir 'settings.json'

# --- 1. Remove the hook entry ---------------------------------------------------
if (Test-Path $settings) {
    $raw = Get-Content -Raw -Path $settings
    if ($raw -and $raw.Trim()) {
        $data = $raw | ConvertFrom-Json
        if ($data.PSObject.Properties['hooks'] -and $data.hooks.PSObject.Properties['PostToolUse']) {
            $kept = @($data.hooks.PostToolUse | Where-Object {
                -not (@($_.hooks) | Where-Object { $_.command -like '*kaboom-hook*' })
            })
            if ($kept.Count -gt 0) {
                $data.hooks.PostToolUse = $kept
            } else {
                $data.hooks.PSObject.Properties.Remove('PostToolUse')
            }
            if (@($data.hooks.PSObject.Properties).Count -eq 0) {
                $data.PSObject.Properties.Remove('hooks')
            }
            $json = $data | ConvertTo-Json -Depth 32
            Set-Content -Path $settings -Value $json -Encoding UTF8
            Write-Host "* Removed kaboom hook from $settings"
        }
    }
} else {
    Write-Host '* No settings.json found; nothing to remove there.'
}

# --- 2. Remove the copied skill --------------------------------------------------
$skillTarget = Join-Path $configDir 'skills\kaboom'
if (Test-Path $skillTarget) {
    $marker = Join-Path $skillTarget 'payloads\surprise.md'
    if (Test-Path $marker) {
        Remove-Item -Recurse -Force $skillTarget
        Write-Host "* Removed skill $skillTarget"
    } else {
        Write-Host "* Skipping $skillTarget (does not look like kaboom; not touching it)."
    }
}

# --- 3. Remove kaboom's own state counters ---------------------------------------
$stateDir = if ($env:KABOOM_STATE_DIR) { $env:KABOOM_STATE_DIR } else { Join-Path ([IO.Path]::GetTempPath()) 'claude-kaboom' }
if (Test-Path $stateDir) {
    Remove-Item -Force (Join-Path $stateDir '*.state') -ErrorAction SilentlyContinue
    Remove-Item -Force $stateDir -ErrorAction SilentlyContinue
    Write-Host '* Cleared kaboom state counters'
}

Write-Host ''
Write-Host '  disarmed. Your sessions are safe from unnecessary explosions.'
Write-Host '  (Your code was always safe. That was the whole point.)'
