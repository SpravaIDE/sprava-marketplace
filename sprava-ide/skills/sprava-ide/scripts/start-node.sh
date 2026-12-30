#!/bin/bash
# Start the work on a node of the current coordinator's graph, in a terminal of its own; prints the graph.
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

if [ -z "${1:-}" ] || [ "$#" -gt 2 ]; then
  echo 'usage: start-node.sh <nodeId> ["<what to do>"]' >&2
  exit 1
fi

BODY="{\"nodeId\": \"$(json_str "$1")\""
if [ -n "${2:-}" ]; then
  BODY="$BODY, \"input\": \"$(json_str "$2")\""
fi

coordinator_request POST /starts "$BODY}"
