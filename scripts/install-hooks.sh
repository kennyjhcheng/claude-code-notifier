#!/usr/bin/env bash
set -euo pipefail

SETTINGS="${HOME}/.claude/settings.json"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required (brew install jq)" >&2
  exit 1
fi

mkdir -p "$(dirname "$SETTINGS")"
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

tmp_file="$(mktemp)"

jq '
  .hooks = (.hooks // {}) |
  .hooks.Notification = [
    {
      "matcher": "idle_prompt",
      "hooks": [
        {
          "type": "command",
          "command": "payload=$(cat); notifier=$(command -v terminal-notifier || true); [ -z \"$notifier\" ] && exit 0; cwd=$(printf '\''%s'\'' \"$payload\" | jq -r '\'' .cwd // .workspace.current_dir // \"unknown\" '\''); cwd=\"${cwd%/}\"; path3=$(printf '\''%s'\'' \"$cwd\" | awk -F/ '\''{n=NF; if(n==0){print \"unknown\"} else if(n==1){print $1} else if(n==2){print $(n-1)\"/\"$n} else {print $(n-2)\"/\"$(n-1)\"/\"$n}}'\''); [ -z \"$path3\" ] && path3=\"unknown\"; \"$notifier\" -title '\''Claude Code'\'' -subtitle '\''Action needed'\'' -message \"${path3}\" -group '\''claude-code-wait'\''; afplay /System/Library/Sounds/Ping.aiff"
        }
      ]
    },
    {
      "matcher": "elicitation_dialog",
      "hooks": [
        {
          "type": "command",
          "command": "payload=$(cat); notifier=$(command -v terminal-notifier || true); [ -z \"$notifier\" ] && exit 0; cwd=$(printf '\''%s'\'' \"$payload\" | jq -r '\'' .cwd // .workspace.current_dir // \"unknown\" '\''); cwd=\"${cwd%/}\"; path3=$(printf '\''%s'\'' \"$cwd\" | awk -F/ '\''{n=NF; if(n==0){print \"unknown\"} else if(n==1){print $1} else if(n==2){print $(n-1)\"/\"$n} else {print $(n-2)\"/\"$(n-1)\"/\"$n}}'\''); [ -z \"$path3\" ] && path3=\"unknown\"; \"$notifier\" -title '\''Claude Code'\'' -subtitle '\''Input requested'\'' -message \"${path3}\" -group '\''claude-code-wait'\''; afplay /System/Library/Sounds/Ping.aiff"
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
          "command": "payload=$(cat); notifier=$(command -v terminal-notifier || true); [ -z \"$notifier\" ] && exit 0; cwd=$(printf '\''%s'\'' \"$payload\" | jq -r '\'' .cwd // .workspace.current_dir // \"unknown\" '\''); cwd=\"${cwd%/}\"; path3=$(printf '\''%s'\'' \"$cwd\" | awk -F/ '\''{n=NF; if(n==0){print \"unknown\"} else if(n==1){print $1} else if(n==2){print $(n-1)\"/\"$n} else {print $(n-2)\"/\"$(n-1)\"/\"$n}}'\''); [ -z \"$path3\" ] && path3=\"unknown\"; \"$notifier\" -title '\''Claude Code'\'' -subtitle '\''Permission required'\'' -message \"${path3}\" -group '\''claude-code-permission'\''; afplay /System/Library/Sounds/Ping.aiff"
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
          "command": "payload=$(cat); notifier=$(command -v terminal-notifier || true); [ -z \"$notifier\" ] && exit 0; cwd=$(printf '\''%s'\'' \"$payload\" | jq -r '\'' .cwd // .workspace.current_dir // \"unknown\" '\''); cwd=\"${cwd%/}\"; path3=$(printf '\''%s'\'' \"$cwd\" | awk -F/ '\''{n=NF; if(n==0){print \"unknown\"} else if(n==1){print $1} else if(n==2){print $(n-1)\"/\"$n} else {print $(n-2)\"/\"$(n-1)\"/\"$n}}'\''); [ -z \"$path3\" ] && path3=\"unknown\"; \"$notifier\" -title '\''Claude Code'\'' -subtitle '\''Done'\'' -message \"${path3}\" -group '\''claude-code-done'\''; afplay /System/Library/Sounds/Hero.aiff"
        }
      ]
    }
  ]
' "$SETTINGS" > "$tmp_file"

mv "$tmp_file" "$SETTINGS"

echo "Installed hooks in $SETTINGS"
