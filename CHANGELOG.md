# Changelog

## v1.0.0 — 2026-08-23

Initial detonation. 💥

- Random explosions via a display-only `PostToolUse` hook
  (~7% per tool event, warmup + cooldown so it stays funny).
- Manual detonation with `/kaboom` (plus 13 styles: `classic`, `mushroom`,
  `anime`, `tiny`, `huge`, `pixel`, `typography`, `warning`, `countdown`,
  `overkill`, `nuclear`, `cat`, `surprise`).
- 12 original ASCII explosions, 20 rotating one-liners.
- Safe installers for macOS/Linux (`install.sh`) and Windows (`install.ps1`),
  both idempotent, both backing up `settings.json` first.
- Plugin manifest for `/plugin marketplace add tuzuminami/claude-code-kaboom`.
- 170+ automated tests asserting that this software does nothing. Loudly.
