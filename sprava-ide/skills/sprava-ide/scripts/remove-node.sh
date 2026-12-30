#!/bin/bash
# Remove a node from the current coordinator's graph, with the dependencies added to and from it.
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

NODE_ID="${1:-}"
if [ -z "$NODE_ID" ]; then
  echo "usage: remove-node.sh <nodeId>" >&2
  exit 1
fi

coordinator_delete /nodes "nodeId=$NODE_ID"
