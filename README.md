# Claude Code Statusline Configurator

A configurable status line for [Claude Code](https://code.claude.com/docs/en/statusline), written in PowerShell, plus a browser-based configurator to design it.

```
Model  : Opus 5.5             | Context: ⣿⣿⣿⣿⣉⣉⣉⣉⣉⣹ 35% → CTX: 139K/400K  | Cache: ⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿ 99%
Effort : ◐ medium w/ thinking | 5h Wndw: ⣿⣿⣿⣿⣉⣉⣉⣉⣉⣹ 35% → RST: 1h 59m     | Tkns : ↓139K ↑6
Session: 0h 44m / ~3.51$      | 7d Wndw: ⣿⣿⣉⣉⣉⣉⣉⣉⣉⣹ 22% → RST: 4d 10h 29m | Lines: +270 -15
```

## Files

| File | Purpose |
|---|---|
| `statusline.ps1` | The status line script Claude Code runs on every render |
| `statusline-configurator.html` | Configurator: open in a browser, design the lines, export `statusline-config.json` |

## Requirements

- **PowerShell 7** (`pwsh`). Windows PowerShell 5.1 is not enough.
- A terminal font with Braille and Powerline glyphs (e.g. a Nerd Font) if you use Braille progress bars or the Powerline style.

## Installation

1. Open `statusline-configurator.html` in a browser, design your status line and export it as `statusline-config.json`.
2. Copy `statusline.ps1` and `statusline-config.json` to `~/.claude/` (`%USERPROFILE%\.claude\` on Windows).
3. Add the status line to `~/.claude/settings.json`:

   ```json
   "statusLine": {
     "type": "command",
     "command": "pwsh -NoProfile -File C:/Users/<USER>/.claude/statusline.ps1"
   }
   ```

4. Restart Claude Code. The status line is complete after the first response of a session.

## Changing the configuration

The configurator stores nothing itself: the exported file is the only place your settings live.
Load it with **📂 Laden** (the configurator UI is in German), change it and save it again with
**⬇ Download statusline-config.json** to `~/.claude/statusline-config.json`.

Export again after updating `statusline-configurator.html`. The export contains the list of known fields,
and the `new_fields_indicator` reports every field missing from it as new.

## Context window

Since Claude Code 2.1.336, `used_percentage` counts against the auto-compact window, while
`context_window_size` reports the model's full window. Unless you set a window yourself, Claude Code
uses `auto`, a size Anthropic tunes per model: on current models with a 1M context window that is
400K, and compaction starts at about 367K. So a 1M model shows `400K` here, not `1M`. See
[Context window and auto-compaction](https://code.claude.com/docs/en/model-config.md#context-window-and-auto-compaction)
for how to change it (`/autocompact`, `--autocompact`, `autoCompactWindow`,
`CLAUDE_CODE_AUTO_COMPACT_WINDOW`). The derived field
`context_window.auto_compact_window_size` holds the auto-compact window; use it as the maximum
next to `used_tokens` (e.g. `CTX: 139K/400K`).

- If `CLAUDE_CODE_AUTO_COMPACT_WINDOW` is set (e.g. `400000` or `400k`), its value is used, capped at
  the model's window. This also covers the moment right after `/clear` or a compaction, when there
  are no tokens to work from yet.
- Otherwise the window is recovered from `total_input_tokens` and `used_percentage`. Right after
  `/clear` it shows the full window until the first response. Below about 16% usage the rounded
  percentage can fit several window sizes, so the value may settle only as the session grows.
- If the payload contradicts the variable (auto-compact off, or Claude Code raised the window
  itself), the recovered value wins.

The window set with `/autocompact` or `autoCompactWindow` in `settings.json` is not read; only the
environment variable is.

## Rate limits

Claude Code reports the 5-hour and 7-day usage itself, but only for claude.ai Pro, Max and Ultra
subscribers and only after the first response of a session. Before that, the status line shows the
values from the previous payload.

Earlier versions shipped a `request-usage.ps1` plugin that fetched these values from the OAuth API.
It has been removed; a leftover `request-usage.ps1` or `rate-limits-cache.json` in `~/.claude/` is
ignored and can be deleted.

## Files created at runtime

Next to the script the status line writes `last-payload.<machine>.json` (the last payload, used for
fallbacks and field discovery) and, if enabled, `statusline-new-fields.<machine>.log`. The machine name
keeps computers that share the folder through a synced drive from overwriting each other. Both files
can be deleted at any time.

## Development

Tests use [Pester](https://pester.dev):

```powershell
Invoke-Pester -Path ./tests
```

`CONTEXT.md` explains the domain vocabulary (payload, field, derived field, …).

## License

[MIT](LICENSE)
