#!/usr/bin/env bash
# SessionStart hook. A record left behind by a previous boot means the session was killed by a reboot.
set -euo pipefail
dir=${CLAUDE_LIVE_SESSIONS:-$HOME/.claude/live-sessions}
boot=$(cat "${BOOT_ID_FILE:-/proc/sys/kernel/random/boot_id}")
input=$(cat)
id=$(jq -r .session_id <<<"$input")
cwd=$(jq -r .cwd <<<"$input")

claude_pid() {
  local p=$PPID
  while [ "$p" -gt 1 ]; do
    [ "$(ps -o comm= -p "$p")" = claude ] && { echo "$p"; return; }
    p=$(ps -o ppid= -p "$p" | tr -d ' ')
  done
  echo "$PPID"
}
pid=${CLAUDE_PID:-$(claude_pid)}

mkdir -p "$dir"
# Tabs closed without SessionEnd firing would otherwise be resurrected after the next reboot.
for f in "$dir"/*; do
  [ -f "$f" ] || continue
  read -r b p _ < "$f"
  [ "$b" = "$boot" ] && ! kill -0 "$p" 2>/dev/null && rm -f "$f"
done
echo "$boot $pid $cwd" > "$dir/$id"
