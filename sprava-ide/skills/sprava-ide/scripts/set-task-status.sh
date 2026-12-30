#!/bin/bash
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
STATUS="$1"
if [ -z "$STATUS" ]; then
  echo "usage: set-task-status.sh <status>" >&2
  exit 1
fi
TASK_ID="${SPRAVA_TASK_ID%%:*}"
if [ -z "$TASK_ID" ]; then
  echo "set-task-status.sh: no task in context (SPRAVA_TASK_ID unset)" >&2
  exit 1
fi
ESC_STATUS=$(printf '%s' "$STATUS" | sed 's/\\/\\\\/g; s/"/\\"/g')
ide_request -X PATCH "http://localhost:$SPRAVA_PORT/api/projects/$SPRAVA_PROJECT_ID/tasks/$TASK_ID/status" \
  -H "Content-Type: application/json" \
  -d "{\"status\": \"$ESC_STATUS\"}"
