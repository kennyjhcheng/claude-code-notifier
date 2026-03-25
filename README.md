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

## Notes

- Notifications are persistent (no `-timeout`), so they stay until dismissed.
- If notifications do not appear, check macOS notification settings for your terminal app.
