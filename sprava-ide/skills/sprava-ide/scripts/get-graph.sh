#!/bin/bash
# Read how everything on the current coordinator's graph stands: standing, what it waits for, its terminal.
# env: $SPRAVA_PORT, $SPRAVA_TERMINAL_ID (present in Sprava IDE terminals)
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/coordinator-request.sh"
set -euo pipefail

require_terminal
ide_request "$(coordinator_url "")"
