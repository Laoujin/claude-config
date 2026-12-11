#!/usr/bin/env bash
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
fails=0

setup() {
  t=$(mktemp -d)
  export CLAUDE_LIVE_SESSIONS=$t/live BOOT_ID_FILE=$t/boot_id
  echo boot-now > "$BOOT_ID_FILE"
  mkdir -p "$CLAUDE_LIVE_SESSIONS"
  printf '#!/bin/sh\nprintf "%%s\\n" "$@" > %s/wt-args\n' "$t" > "$t/wt"
  chmod +x "$t/wt"
  export WT=$t/wt
}

check() {
  if eval "$2"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}

register() { CLAUDE_PID=$1 "$here/register.sh" <<<"{\"session_id\":\"$2\",\"cwd\":\"$3\"}"; }

setup
register $$ s1 "/home/w/my proj"
check "register records boot, pid and cwd" '[ "$(cat "$t/live/s1")" = "boot-now $$ /home/w/my proj" ]'

setup
echo "boot-now 999999 /x" > "$t/live/dead"
echo "boot-old 999999 /y" > "$t/live/victim"
register $$ s2 /z
check "register prunes dead sessions of the current boot" '[ ! -e "$t/live/dead" ]'
check "register keeps sessions killed by an earlier boot" '[ -e "$t/live/victim" ]'

setup
register $$ s3 /z
"$here/unregister.sh" <<<'{"session_id":"s3"}'
check "unregister removes the record" '[ ! -e "$t/live/s3" ]'

setup
echo "boot-now $$ /live" > "$t/live/running"
"$here/claude-restore"
check "restore skips sessions of the current boot" '[ -e "$t/live/running" ] && [ ! -e "$t/wt-args" ]'

setup
echo "boot-old 1 /a" > "$t/live/v1"
echo "boot-old 2 /b c" > "$t/live/v2"
"$here/claude-restore"
check "restore moves victims to restoring/" '[ -e "$t/live/restoring/v1" ] && [ -e "$t/live/restoring/v2" ] && [ ! -e "$t/live/v1" ]'
check "restore opens one tab per victim in a single wt call" '[ "$(grep -c "^nt$" "$t/wt-args")" = 2 ] && grep -qx ";" "$t/wt-args"'
check "restore passes session id to resume" 'grep -qx v1 "$t/wt-args" && grep -qx v2 "$t/wt-args"'
check "restore titles tabs by folder name" 'grep -qx "b c" "$t/wt-args"'

exit $fails
