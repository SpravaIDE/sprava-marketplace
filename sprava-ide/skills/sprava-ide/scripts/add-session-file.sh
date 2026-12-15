#!/bin/bash
# POST a file to the current session's file list in the Sprava IDE (any Sprava terminal).
# env: $SPRAVA_PORT, $SPRAVA_TERMINAL_ID (present in Sprava IDE terminals)
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
set -euo pipefail

FILE_PATH="${1:-}"
if [ -z "$FILE_PATH" ]; then
  echo "usage: add-session-file.sh <absolute-path>" >&2
  exit 1
fi

if [ -z "${SPRAVA_PORT:-}" ] || [ -z "${SPRAVA_TERMINAL_ID:-}" ]; then
  echo "add-session-file.sh: \$SPRAVA_PORT and \$SPRAVA_TERMINAL_ID must be set (run inside a Sprava IDE terminal)" >&2
  exit 1
fi

ESC_PATH=$(printf '%s' "$FILE_PATH" | sed 's/\\/\\\\/g; s/"/\\"/g')

ide_request -X POST \
  "http://localhost:$SPRAVA_PORT/api/terminals/$SPRAVA_TERMINAL_ID/sessionfiles" \
  -H "Content-Type: application/json" \
  -d "{\"filePath\": \"$ESC_PATH\"}"
