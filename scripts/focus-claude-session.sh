#!/usr/bin/env bash
set -euo pipefail

pane_id="${1:-}"
cwd="${2:-$HOME}"
display_label="${3:-Claude Code}"
iterm_session_id="${4:-}"
tty_path="${5:-}"
notifier="$(command -v terminal-notifier || true)"
matched_client_tty=""

json_quote() {
  python3 -c 'import json,sys; print(json.dumps(sys.argv[1]))' "$1"
}

normalize_tty() {
  case "$1" in
    /dev/*) printf '%s' "$1" ;;
    *) printf '' ;;
  esac
}

normalize_iterm_session_id() {
  case "$1" in
    *:*) printf '%s' "${1##*:}" ;;
    *) printf '%s' "$1" ;;
  esac
}

activate_iterm() {
  osascript <<'APPLESCRIPT'
tell application "iTerm"
  activate
end tell
APPLESCRIPT
}

notify_stale_pane() {
  [ -z "$notifier" ] && return 0
  "$notifier" -title 'Claude Code' -subtitle 'Session unavailable' -message "$display_label" -group 'claude-code-focus-fallback' >/dev/null 2>&1 || true
}

focus_existing_iterm_session() {
  local raw_session_id="$1"
  local normalized_session_id="$2"
  local target_tty="$3"
  local result status_line tty_line

  matched_client_tty=""
  [ -z "$raw_session_id" ] && [ -z "$normalized_session_id" ] && [ -z "$target_tty" ] && return 1

  result="$(osascript - "$raw_session_id" "$normalized_session_id" "$target_tty" <<'APPLESCRIPT'
on run argv
  set rawSessionId to item 1 of argv
  set normalizedSessionId to item 2 of argv
  set targetTty to item 3 of argv

  tell application "iTerm"
    repeat with w in windows
      repeat with t in tabs of w
        repeat with s in sessions of t
          set sessionMatches to false
          set sessionIdText to ""
          set sessionTtyText to ""

          try
            set sessionIdText to (id of s as text)
          end try

          try
            set sessionTtyText to (tty of s as text)
          end try

          if rawSessionId is not "" and sessionIdText is rawSessionId then
            set sessionMatches to true
          end if

          if sessionMatches is false and normalizedSessionId is not "" and sessionIdText is normalizedSessionId then
            set sessionMatches to true
          end if

          if sessionMatches is false and targetTty is not "" and sessionTtyText is targetTty then
            set sessionMatches to true
          end if

          if sessionMatches then
            if (is hotkey window of w) then
              tell w to reveal hotkey window
              delay 0.05
            else
              try
                tell w to select
              end try
            end if

            tell s to select
            activate
            return "matched" & linefeed & sessionTtyText
          end if
        end repeat
      end repeat
    end repeat
  end tell

  return "not_found"
end run
APPLESCRIPT
)" || return 1

  status_line=${result%%$'\n'*}
  [ "$status_line" = "matched" ] || return 1

  if [ "$result" != "$status_line" ]; then
    tty_line=${result#*$'\n'}
    matched_client_tty="$(normalize_tty "$tty_line")"
  fi

  return 0
}

retarget_tmux_client() {
  local client_tty="$1"
  local session_name="$2"
  local window_id="$3"
  local target_pane_id="$4"

  [ -z "$client_tty" ] && return 1
  [ -z "$session_name" ] && return 1
  [ -z "$window_id" ] && return 1

  tmux list-clients -F '#{client_tty}' 2>/dev/null | grep -Fx "$client_tty" >/dev/null || return 1
  tmux switch-client -c "$client_tty" -t "$session_name" \; select-window -t "$window_id" \; select-pane -t "$target_pane_id" >/dev/null 2>&1 || return 1
}

open_tmux_in_iterm() {
  local session_name="$1"
  local window_id="$2"
  local target_pane_id="$3"
  local escaped_cwd attach_cmd command_json

  escaped_cwd=$(printf '%q' "$cwd")
  attach_cmd="cd $escaped_cwd && tmux attach-session -t $(printf '%q' "$session_name")"

  if [ -n "$window_id" ]; then
    attach_cmd="$attach_cmd \\; select-window -t $(printf '%q' "$window_id")"
  fi

  if [ -n "$target_pane_id" ]; then
    attach_cmd="$attach_cmd \\; select-pane -t $(printf '%q' "$target_pane_id")"
  fi

  command_json=$(json_quote "$attach_cmd")

  osascript <<APPLESCRIPT
tell application "iTerm"
  activate
  create window with default profile
  tell current session of current window
    write text $command_json
  end tell
end tell
APPLESCRIPT
}

tty_path="$(normalize_tty "$tty_path")"
normalized_iterm_session_id="$(normalize_iterm_session_id "$iterm_session_id")"

if [ -z "$pane_id" ]; then
  activate_iterm
  exit 0
fi

if ! tmux display-message -p -t "$pane_id" '#{pane_id}' >/dev/null 2>&1; then
  activate_iterm
  notify_stale_pane
  exit 0
fi

session_name="$(tmux display-message -p -t "$pane_id" '#{session_name}')"
window_id="$(tmux display-message -p -t "$pane_id" '#{window_id}')"

if focus_existing_iterm_session "$iterm_session_id" "$normalized_iterm_session_id" "$tty_path"; then
  retarget_tmux_client "${matched_client_tty:-$tty_path}" "$session_name" "$window_id" "$pane_id" || true
  activate_iterm
  exit 0
fi

if [ -n "$window_id" ]; then
  tmux select-window -t "$window_id" >/dev/null 2>&1 || true
fi

tmux select-pane -t "$pane_id" >/dev/null 2>&1 || true

if [ -n "$session_name" ]; then
  open_tmux_in_iterm "$session_name" "$window_id" "$pane_id"
  exit 0
fi

activate_iterm
