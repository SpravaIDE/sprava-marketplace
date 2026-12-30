#!/bin/bash
# Make one node of the current coordinator's graph wait for another, or undo that.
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
WAITS_FOR="${2:-}"
MODE="${3:-add}"
if [ -z "$NODE_ID" ] || [ -z "$WAITS_FOR" ] || { [ "$MODE" != "add" ] && [ "$MODE" != "remove" ]; }; then
  echo "usage: set-node-dependency.sh <nodeId> <waitsForNodeId> [remove]" >&2
  exit 1
fi

if [ "$MODE" = "remove" ]; then
  coordinator_delete /dependencies "nodeId=$NODE_ID" "waitsFor=$WAITS_FOR"
else
  coordinator_request POST /dependencies \
    "{\"nodeId\": \"$(json_str "$NODE_ID")\", \"waitsFor\": \"$(json_str "$WAITS_FOR")\"}"
fi
