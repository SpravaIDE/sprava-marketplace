#!/bin/bash
# Add a task, a subtask, or a named session with no task to the current coordinator's graph.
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

usage() {
  echo "usage: add-node.sh task <taskId> [subtaskId]" >&2
  echo "       add-node.sh session <name>" >&2
  exit 1
}

KIND="${1:-}"
SUBJECT="${2:-}"
if [ -z "$SUBJECT" ]; then
  usage
fi

case "$KIND:$#" in
  task:2) BODY="{\"kind\": \"task\", \"taskId\": \"$(json_str "$SUBJECT")\"}" ;;
  task:3) BODY="{\"kind\": \"task\", \"taskId\": \"$(json_str "$SUBJECT:$3")\"}" ;;
  session:2) BODY="{\"kind\": \"session\", \"name\": \"$(json_str "$SUBJECT")\"}" ;;
  *) usage ;;
esac

coordinator_request POST /nodes "$BODY"
