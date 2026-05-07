#!/usr/bin/env bash
set -euo pipefail

SETTINGS="${HOME}/.claude/settings.json"
FOCUS_SCRIPT="/Users/bytedance/claude-code-notifier/scripts/focus-claude-session.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required (brew install jq)" >&2
  exit 1
fi

mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

tmp_file="$(mktemp)"

build_command() {
  local subtitle="$1"
  local group="$2"
  local sound="$3"

  cat <<EOF
payload=\$(cat); notifier=\$(command -v terminal-notifier || true); [ -z "\$notifier" ] && exit 0; focus_script="$FOCUS_SCRIPT"; cwd=\$(printf '%s' "\$payload" | jq -r '.cwd // .workspace.current_dir // "unknown"'); cwd="\${cwd%/}"; path3=\$(printf '%s' "\$cwd" | awk -F/ '{n=NF; if(n==0){print "unknown"} else if(n==1){print \$1} else if(n==2){print \$(n-1)"/"\$n} else {print \$(n-2)"/"\$(n-1)"/"\$n}}'); [ -z "\$path3" ] && path3="unknown"; pane_id=\$(printf '%s' "\$payload" | jq -r '.tmux_pane_id // .tmux.pane_id // .metadata.tmux_pane_id // empty'); if [ -z "\$pane_id" ] || [ "\$pane_id" = null ]; then pane_id="\${TMUX_PANE:-}"; fi; iterm_session_id="\${ITERM_SESSION_ID:-}"; tty_path=\$(tty 2>/dev/null || true); case "\$tty_path" in /dev/*) ;; *) tty_path="";; esac; execute_cmd=\$(printf '%q ' "\$focus_script" "\$pane_id" "\$cwd" "\$path3" "\$iterm_session_id" "\$tty_path"); "\$notifier" -title 'Claude Code' -subtitle '$subtitle' -message "\${path3}" -group '$group' -activate 'com.googlecode.iterm2' -execute "\$execute_cmd"; afplay /System/Library/Sounds/$sound.aiff
EOF
}

NOTIFICATION_IDLE="$(build_command "Action needed" "claude-code-wait" "Ping")"
NOTIFICATION_INPUT="$(build_command "Input requested" "claude-code-wait" "Ping")"
NOTIFICATION_PERMISSION="$(build_command "Permission required" "claude-code-permission" "Ping")"
NOTIFICATION_DONE="$(build_command "Done" "claude-code-done" "Hero")"

jq \
  --arg notification_idle "$NOTIFICATION_IDLE" \
  --arg notification_input "$NOTIFICATION_INPUT" \
  --arg notification_permission "$NOTIFICATION_PERMISSION" \
  --arg notification_done "$NOTIFICATION_DONE" \
  '
  .hooks = (.hooks // {}) |
  .hooks.Notification = [
    {
      "matcher": "idle_prompt",
      "hooks": [
        {
          "type": "command",
          "command": $notification_idle
        }
      ]
    },
    {
      "matcher": "elicitation_dialog",
      "hooks": [
        {
          "type": "command",
          "command": $notification_input
        }
      ]
    }
  ] |
  .hooks.PermissionRequest = [
    {
      "matcher": "*",
      "hooks": [
        {
          "type": "command",
          "command": $notification_permission
        }
      ]
    }
  ] |
  .hooks.Stop = [
    {
      "matcher": "*",
      "hooks": [
        {
          "type": "command",
          "command": $notification_done
        }
      ]
    }
  ]
' "$SETTINGS" > "$tmp_file"

mv "$tmp_file" "$SETTINGS"

echo "Installed hooks in $SETTINGS"
