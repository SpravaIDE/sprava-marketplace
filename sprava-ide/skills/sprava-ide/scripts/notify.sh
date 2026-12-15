#!/bin/bash
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
MESSAGE="$1"
LEVEL="${2:-info}"
if [ -z "$MESSAGE" ]; then
  echo "usage: notify.sh <message> [level]" >&2
  exit 1
fi
ESC_MESSAGE=$(printf '%s' "$MESSAGE" | sed 's/\\/\\\\/g; s/"/\\"/g')
ide_request -X POST "http://localhost:$SPRAVA_PORT/api/terminals/$SPRAVA_TERMINAL_ID/notify" \
  -H "Content-Type: application/json" \
  -d "{\"message\": \"$ESC_MESSAGE\", \"level\": \"$LEVEL\"}"
