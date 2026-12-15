#!/bin/bash
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
ID="$1"
LABEL="$2"
COMMAND="$3"
MODE="${4:-normal}"
COLOR="$5"
if [ -z "$ID" ] || [ -z "$LABEL" ] || [ -z "$COMMAND" ]; then
  echo "usage: add-context-button.sh <id> <label> <command> [mode] [color]" >&2
  exit 1
fi
ESC_ID=$(printf '%s' "$ID" | sed 's/\\/\\\\/g; s/"/\\"/g')
ESC_LABEL=$(printf '%s' "$LABEL" | sed 's/\\/\\\\/g; s/"/\\"/g')
ESC_COMMAND=$(printf '%s' "$COMMAND" | sed 's/\\/\\\\/g; s/"/\\"/g')
if [ -n "$COLOR" ]; then
  ESC_COLOR=$(printf '%s' "$COLOR" | sed 's/\\/\\\\/g; s/"/\\"/g')
  BODY="{\"id\": \"$ESC_ID\", \"label\": \"$ESC_LABEL\", \"command\": \"$ESC_COMMAND\", \"mode\": \"$MODE\", \"color\": \"$ESC_COLOR\"}"
else
  BODY="{\"id\": \"$ESC_ID\", \"label\": \"$ESC_LABEL\", \"command\": \"$ESC_COMMAND\", \"mode\": \"$MODE\"}"
fi
ide_request -X POST "http://localhost:$SPRAVA_PORT/api/terminals/$SPRAVA_TERMINAL_ID/contextbuttons" \
  -H "Content-Type: application/json" \
  -d "$BODY"
