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
if [ -z "$ID" ]; then
  echo "usage: remove-context-button.sh <id>" >&2
  exit 1
fi
ide_request -X DELETE "http://localhost:$SPRAVA_PORT/api/terminals/$SPRAVA_TERMINAL_ID/contextbuttons/$ID"
