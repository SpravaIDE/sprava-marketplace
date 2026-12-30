#!/bin/bash
# Send a message or an answer to the session at work on a node of the current coordinator's graph.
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
  cat >&2 <<'EOF'
usage: send-to-node.sh message <nodeId> "<text>" [--from-developer]
       send-to-node.sh allow   <nodeId> <requestId>
       send-to-node.sh deny    <nodeId> <requestId> ["<reason>"] [--from-developer]
       send-to-node.sh answer  <nodeId> <requestId> "<answer>"...   (one per question, in order)
EOF
  exit 1
}

ACTION="${1:-}"
NODE="${2:-}"
SUBJECT="${3:-}"
[ -n "$ACTION" ] && [ -n "$NODE" ] && [ -n "$SUBJECT" ] || usage
shift 3

FROM_DEVELOPER=""
if [ "$#" -gt 0 ] && [ "${!#}" = "--from-developer" ]; then
  FROM_DEVELOPER=', "fromDeveloper": true'
  set -- "${@:1:$#-1}"
fi

BODY="{\"nodeId\": \"$(json_str "$NODE")\"$FROM_DEVELOPER"
REQUEST="$BODY, \"requestId\": \"$(json_str "$SUBJECT")\", \"decision\": \"$ACTION\""

case "$ACTION:$#" in
  message:0) coordinator_request POST /messages "$BODY, \"text\": \"$(json_text "$SUBJECT")\"}" ;;
  allow:0 | deny:0) coordinator_request POST /answers "$REQUEST}" ;;
  deny:1) coordinator_request POST /answers "$REQUEST, \"reason\": \"$(json_text "$1")\"}" ;;
  answer:0) usage ;;
  answer:*)
    ANSWERS=""
    for answer in "$@"; do
      ANSWERS="$ANSWERS${ANSWERS:+, }\"$(json_text "$answer")\""
    done
    coordinator_request POST /answers "$REQUEST, \"answers\": [$ANSWERS]}"
    ;;
  *) usage ;;
esac
