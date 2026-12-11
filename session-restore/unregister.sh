#!/usr/bin/env bash
set -euo pipefail
dir=${CLAUDE_LIVE_SESSIONS:-$HOME/.claude/live-sessions}
rm -f "$dir/$(jq -r .session_id)"
