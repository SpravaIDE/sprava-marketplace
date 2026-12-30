#!/bin/bash
# POST a task launch to the Sprava IDE — opens a terminal for <taskId> (optionally <subtaskId>).
# Runs the project's default run configuration for that scope; pass <input> to run a free-form
# command/prompt instead. Reuses the calling terminal's pane when it is completed/idle (via
# $SPRAVA_TERMINAL_ID), otherwise opens a new tab.
# env: $SPRAVA_PORT, $SPRAVA_PROJECT_ID (and $SPRAVA_TERMINAL_ID in Sprava IDE claude terminals)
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
  echo "launch-task.sh: \$SPRAVA_PORT and \$SPRAVA_PROJECT_ID must be set (run inside a Sprava IDE terminal)" >&2
  exit 1
fi

TASK_ID="${1:-}"
SUBTASK_ID="${2:-}"
INPUT="${3:-}"
if [ -z "$TASK_ID" ]; then
  echo "usage: launch-task.sh <taskId> [subtaskId] [input]" >&2
  exit 1
fi

json_str() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

BODY="{"
SEP=""
if [ -n "$SUBTASK_ID" ]; then
  BODY="$BODY$SEP\"subtaskId\": \"$(json_str "$SUBTASK_ID")\""
  SEP=", "
fi
if [ -n "$INPUT" ]; then
  BODY="$BODY$SEP\"input\": \"$(json_str "$INPUT")\""
  SEP=", "
fi
if [ -n "${SPRAVA_TERMINAL_ID:-}" ]; then
  BODY="$BODY$SEP\"originTerminalId\": \"$(json_str "$SPRAVA_TERMINAL_ID")\""
  SEP=", "
fi
BODY="$BODY}"

ide_request -X POST \
  -H "Content-Type: application/json" \
  -d "$BODY" \
  "http://localhost:$SPRAVA_PORT/api/projects/$SPRAVA_PROJECT_ID/tasks/$TASK_ID/launch"
