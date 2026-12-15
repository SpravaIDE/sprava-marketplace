#!/bin/bash
# GET the current task's next actionable subtask (not started, no live session) from the Sprava IDE.
# env: $SPRAVA_PORT, $SPRAVA_PROJECT_ID, $SPRAVA_TASK_ID (present in Sprava IDE task terminals)
# Resolve this script's real folder through any symlinks (no readlink -f: macOS bash 3.2 lacks it).
SELF="${BASH_SOURCE[0]}"
while [ -L "$SELF" ]; do
  LINK_DIR="$(cd -P "$(dirname "$SELF")" && pwd)"
  SELF="$(readlink "$SELF")"
  case "$SELF" in /*) ;; *) SELF="$LINK_DIR/$SELF" ;; esac
done
source "$(cd -P "$(dirname "$SELF")" && pwd)/lib/ide-request.sh"
set -euo pipefail

if [ -z "${SPRAVA_PORT:-}" ] || [ -z "${SPRAVA_PROJECT_ID:-}" ]; then
  echo "get-next-task.sh: \$SPRAVA_PORT and \$SPRAVA_PROJECT_ID must be set (run inside a Sprava IDE terminal)" >&2
  exit 1
fi

TASK_ID="${SPRAVA_TASK_ID:-}"
TASK_ID="${TASK_ID%%:*}"
if [ -z "$TASK_ID" ]; then
  echo "get-next-task.sh: no task in context (\$SPRAVA_TASK_ID unset)" >&2
  exit 1
fi

ide_request \
  "http://localhost:$SPRAVA_PORT/api/projects/$SPRAVA_PROJECT_ID/tasks/$TASK_ID/subtasks/next"
