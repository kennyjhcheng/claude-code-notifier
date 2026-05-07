# claude-code-notifier

A Claude Code plugin + installer that enables macOS banner notifications via `terminal-notifier` for:

- input needed (`Notification` / `idle_prompt`)
- dialog input (`Notification` / `elicitation_dialog`)
- permission prompts (`PermissionRequest`)
- task completion (`Stop`)

Messages show the last 3 path segments from the current working directory.

## Requirements

- macOS
- `terminal-notifier` (`brew install terminal-notifier`)
- `jq` (`brew install jq`)

## Install (One-line)

```bash
curl -fsSL https://raw.githubusercontent.com/kennyjhcheng/claude-code-notifier/main/scripts/install-hooks.sh | bash
```

## Install (Plugin)

```bash
claude plugin add https://github.com/kennyjhcheng/claude-code-notifier
```

This plugin ships hook definitions in `hooks/hooks.json`.

## Install (Script)

```bash
bash scripts/install-hooks.sh
```

This updates `~/.claude/settings.json` directly and configures `Notification`, `PermissionRequest`, and `Stop` hooks.

## Click-to-focus behavior

Clicking a notification tries to return you to the Claude session that emitted it.

The hook captures and passes these identifiers into `scripts/focus-claude-session.sh`:

- `tmux_pane_id` from the Claude hook payload or `TMUX_PANE`
- `ITERM_SESSION_ID` from the shell environment
- `tty` from `tty` when available
- `cwd` and a shortened display path

Focus order:

1. Validate that the target tmux pane still exists.
2. Try to find an existing iTerm session by exact `ITERM_SESSION_ID`.
3. Try to find an existing iTerm session by exact `tty`.
4. If found, focus that existing iTerm location.
5. If not found, open a new iTerm window and attach the correct tmux session/window/pane.

Hotkey window note:

- iTerm hotkey windows use a different AppleScript path. The focus script normalizes `ITERM_SESSION_ID` (for example `w0t0p0:<guid>` → `<guid>`) and reveals the hotkey window before selecting the session.

## Maintenance notes

- Main files:
  - `hooks/hooks.json`
  - `scripts/install-hooks.sh`
  - `scripts/focus-claude-session.sh`
- `scripts/install-hooks.sh` is the installer source of truth for `~/.claude/settings.json`.
- After changing hook wiring, run `bash scripts/install-hooks.sh` to reinstall the hooks.
- Quick validation:
  - `jq -e . hooks/hooks.json`
  - `bash -n scripts/install-hooks.sh`
  - `bash -n scripts/focus-claude-session.sh`
- If click-to-focus starts opening a new window again, check whether the running Claude session still has `ITERM_SESSION_ID`; if not, it will fall back to tty matching or the new-window attach path.

## Notes

- Notifications are persistent (no `-timeout`), so they stay until dismissed.
- If notifications do not appear, check macOS notification settings for your terminal app.
