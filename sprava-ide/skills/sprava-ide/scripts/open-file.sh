#!/bin/bash
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
MODE="tab"
if [ "$1" = "--split" ]; then
  MODE="split"
  shift
fi
TASK_ID_JSON="null"
if [ -n "$SPRAVA_TASK_ID" ]; then
  TASK_ID_JSON="\"$SPRAVA_TASK_ID\""
fi
TERMINAL_ID_JSON="null"
if [ -n "$SPRAVA_TERMINAL_ID" ]; then
  TERMINAL_ID_JSON="\"$SPRAVA_TERMINAL_ID\""
fi
ide_request -X POST "http://localhost:$SPRAVA_PORT/api/projects/$SPRAVA_PROJECT_ID/openfile" \
  -H "Content-Type: application/json" \
  -d "{\"filePath\": \"$1\", \"lineNumber\": ${2:-null}, \"mode\": \"$MODE\", \"taskId\": $TASK_ID_JSON, \"terminalId\": $TERMINAL_ID_JSON}"
