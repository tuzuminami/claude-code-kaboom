<div align="center">

# KABOOM 💥

**Your Claude Code session randomly explodes. That's it.**

A completely useless Claude Code skill.<br>
**It does nothing. Loudly.**

<img src="assets/demo.svg" width="720" alt="A Claude Code session exploding for no reason, then continuing as if nothing happened. Because nothing did.">

[Install](#install) · [Usage](#usage) · [The arsenal](#the-arsenal) · [Safety](#safety--what-it-does-not-do) · [日本語](README.ja.md)

</div>

---

You're coding. Claude is reading files, fixing bugs, being productive. Suddenly:

```text
                     _.-~~~~~-._
                  .-~           ~-.
                 /    .-~~~-.      \
                |    (  ...  )      |
                 \    '-...-'      /
                  '-._         _.-'
                      )       (
                     (         )
                      |,,,,,,,|
                      |;;;;;;;|
                     /;;;;;;;;;\
                _.-~';;;;;;;;;;;'~-._
              (____;;;;;;;;;;;;;;;____)
                ~~~~~~~~~~~~~~~~~~~~~
              [ tactical mushroom deployed ]

   💥  PRODUCTIVITY INTERRUPTED  💥
```

Nothing breaks. No file was touched. Claude didn't even notice — the explosion
is rendered by a display-only hook and never enters the model's context.
Your work continues exactly where it left off.

That's the whole product.

## Install

```bash
git clone https://github.com/tuzuminami/claude-code-kaboom ~/.claude/kaboom
~/.claude/kaboom/install.sh
```

Windows (PowerShell):

```powershell
git clone https://github.com/tuzuminami/claude-code-kaboom "$HOME\.claude\kaboom"
& "$HOME\.claude\kaboom\install.ps1"
```

Restart Claude Code. Done. Zero configuration required.

The installer adds exactly one `PostToolUse` hook to `~/.claude/settings.json`
(after backing it up) and links the `/kaboom` skill. It's idempotent and never
touches your other settings. Read it first — it's short: [`install.sh`](install.sh).

<details>
<summary>Alternative: install as a plugin</summary>

```text
/plugin marketplace add tuzuminami/claude-code-kaboom
/plugin install kaboom@claude-code-kaboom
```

Note: the plugin route namespaces the manual command as `/kaboom:kaboom`
(macOS/Linux; the plugin hook uses bash). The installer route above gives you
the short `/kaboom`, which is objectively funnier.

</details>

## Usage

There is no usage. You code. Sometimes it explodes.

### Random explosions

While you work, every completed tool call rolls the dice:

- **~7% chance** per tool event
- **warmup** — never during the first 5 tool events of a session
- **cooldown** — never twice within 8 tool events

Tuned so it stays funny instead of becoming a lifestyle. All three numbers are
[configurable](#configuration).

### `/kaboom` — manual detonation

For when you can't wait for fate:

```text
/kaboom
/kaboom huge
/kaboom tiny
/kaboom nuclear
/kaboom cat
/kaboom surprise
```

Styles: `classic` `mushroom` `anime` `tiny` `huge` `pixel` `typography`
`warning` `countdown` `overkill` `nuclear` `cat` `surprise`

## The arsenal

Twelve original, terminal-safe explosions, paired with rotating one-liners.
A sampling:

**`/kaboom tiny`**

```text
   . * .
  * boop *
   ' * '
(smallest possible kaboom)
```

**`/kaboom typography`**

```text
     ██╗  ██╗ █████╗ ██████╗  ██████╗  ██████╗ ███╗   ███╗
     ██║ ██╔╝██╔══██╗██╔══██╗██╔═══██╗██╔═══██╗████╗ ████║
     █████╔╝ ███████║██████╔╝██║   ██║██║   ██║██╔████╔██║
     ██╔═██╗ ██╔══██║██╔══██╗██║   ██║██║   ██║██║╚██╔╝██║
     ██║  ██╗██║  ██║██████╔╝╚██████╔╝╚██████╔╝██║ ╚═╝ ██║
     ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝  ╚═════╝  ╚═════╝ ╚═╝     ╚═╝
```

**`/kaboom warning`**

```text
      ┌───────────────────────────────────┐
      │  ⚠  WARNING: EXPLOSION IMMINENT   │
      │     (this warning is decorative)  │
      └───────────────────────────────────┘
                       .
                      . .
                   \  | |  /
                --  \ \|/ /  --
               ---- ( BOOM ) ----
                --  / /|\ \  --
                   /  | |  \
                      ' '
                       '
      ┌───────────────────────────────────┐
      │  ✓  EXPLOSION DELIVERED ON TIME   │
      └───────────────────────────────────┘
```

**`/kaboom cat`**

```text
            \    |    /
          .  \   |   /  .
        --- ( K A B O O M ) ---
          '  /   |   \  '
            /    |    \
             /\_/\
            ( o.o )   <- witnessed everything
             > ^ <       will testify to nothing
```

Eight more in [`ascii/`](ascii/). Or just run `/kaboom surprise`.

## Configuration

You don't need any. But if you must:

| Env var | Default | Meaning |
|---|---|---|
| `KABOOM_CHANCE` | `7` | % chance per tool event |
| `KABOOM_COOLDOWN` | `8` | min tool events between explosions |
| `KABOOM_WARMUP` | `5` | quiet tool events at session start |
| `KABOOM_DISABLED` | `0` | set `1` to mute without uninstalling |

Set them in `~/.claude/settings.json`:

```json
{
  "env": { "KABOOM_CHANCE": "15" }
}
```

Or create `~/.claude/kaboom.config.json`:

```json
{ "chance": 15, "cooldown": 6, "warmup": 3 }
```

Env vars win over the config file. `KABOOM_CHANCE=100` is a valid life choice.

## Safety / What it DOES NOT do

This is a joke, but the implementation is not. The hook's entire contract:
exit `0`, print either nothing or a single display-only `systemMessage`.

### Does this modify my code?

No.

### Does Claude see the explosion?

No. The random hook uses Claude Code's `systemMessage` hook output, which is
rendered to *you* and — per Claude Code's documented behavior — is **not**
added to the model context. The ASCII art never reaches Claude. Claude's
reasoning, tool results, and decisions are byte-identical to a session
without kaboom.

The only footprint of manual `/kaboom` is the skill's own instructions plus
Claude reading one ~80-byte decoy file (the "detonator"). The art itself still
travels through the display-only channel.

### Can it block, slow down, or change tool calls?

No. It runs on `PostToolUse` — after the tool already finished — always exits
`0`, and never emits `decision`, `continue`, `additionalContext`,
`suppressOutput`, or any other behavior-altering field. The test suite
[asserts all of this](tests/test_hook.sh).

### Does it send telemetry?

No.

### Does it access the network?

No. There isn't a single network call in this repository.

### What does it write to disk?

A counter file of about ten bytes (for warmup/cooldown) in its own temp
directory. That's it. It never reads your code, your prompts, or your
transcripts.

### Why does this exist?

Yes.

## Uninstall

```bash
~/.claude/kaboom/uninstall.sh   # or uninstall.ps1 on Windows
```

Removes only what the installer added. Your other hooks and settings survive.
Unlike the explosions, which also never damaged anything.

## Privacy

Kaboom does not:

- read your code
- read your prompts
- read your transcripts
- upload anything
- call any API
- collect analytics
- modify your project

## Why?

> Because coding assistants were becoming too productive.

## License

[MIT](LICENSE). Explode responsibly.

---

<div align="center">

*If your thread exploded successfully, the software is working as intended.*

</div>
