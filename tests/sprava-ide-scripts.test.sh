#!/bin/bash
# Runs every sprava-ide helper script against a stub IDE Server and checks that an IDE refusal
# makes the script fail with the IDE's reason, and that a success keeps the script's output.
# usage: bash tests/sprava-ide-scripts.test.sh   (needs node and curl)
set -uo pipefail

SCRIPTS="$(cd "$(dirname "${BASH_SOURCE[0]}")/../sprava-ide/skills/sprava-ide/scripts" && pwd)"
WORK=$(mktemp -d)
STUB_PID=""
trap 'if [ -n "$STUB_PID" ]; then kill "$STUB_PID" 2>/dev/null; fi; rm -rf "$WORK"' EXIT

cat > "$WORK/stub.js" <<'JS'
const http = require('http');
const [status, body] = [Number(process.argv[2]), process.argv[3]];
const server = http.createServer((request, response) => {
  request.resume();
  request.on('end', () => {
    response.writeHead(status, { 'Content-Type': 'application/json' });
    response.end(body);
  });
});
server.listen(0, () => console.log(server.address().port));
JS

start_stub() {
  if [ -n "$STUB_PID" ]; then
    kill "$STUB_PID" 2>/dev/null
    wait "$STUB_PID" 2>/dev/null
  fi
  rm -f "$WORK/port"
  node "$WORK/stub.js" "$1" "$2" > "$WORK/port" &
  STUB_PID=$!
  until [ -s "$WORK/port" ]; do sleep 0.05; done
  PORT=$(cat "$WORK/port")
}

# Each line: script and its arguments for a call the IDE would accept.
CALLS=(
  "set-task-status.sh in-progress"
  "open-file.sh /tmp/a.ts 3"
  "notify.sh hello success"
  "close-terminal.sh"
  "set-terminal-completed.sh"
  "update-terminal-label.sh Label"
  "get-viewstate.sh"
  "add-context-button.sh b1 Build make"
  "add-context-launch-button.sh b2 Next T-2 1 normal"
  "remove-context-button.sh b1"
  "clear-context-buttons.sh"
  "add-session-file.sh /tmp/a.md"
  "get-task-data.sh"
  "get-task-list.sh"
  "get-next-task.sh"
  "launch-task.sh T-2"
)

# Scripts reached through symlinks: an absolute one, and a relative one pointing at it.
mkdir -p "$WORK/bin"
ln -s "$SCRIPTS/set-task-status.sh" "$WORK/bin/set-status-link"
ln -s set-status-link "$WORK/bin/set-status-relative-link"
LINK_CALLS=(
  "$WORK/bin/set-status-link in-progress"
  "$WORK/bin/set-status-relative-link in-progress"
)

FAILURES=0
fail() {
  echo "FAIL: $1"
  FAILURES=$((FAILURES + 1))
}

run_call() {
  local call="$1"
  # shellcheck disable=SC2086
  set -- $call
  local script="$1"
  shift
  case "$script" in /*) ;; *) script="$SCRIPTS/$script" ;; esac
  SPRAVA_PORT="$PORT" SPRAVA_PROJECT_ID=proj-1 SPRAVA_TASK_ID=T-1 SPRAVA_TERMINAL_ID=term-1 \
    "$script" "$@" > "$WORK/out" 2> "$WORK/err"
}

start_stub 400 '{"error":"The IDE refused this call"}'
for call in "${CALLS[@]}" "${LINK_CALLS[@]}"; do
  run_call "$call"
  code=$?
  if [ "$code" -eq 0 ]; then
    fail "$call exits 0 when the IDE answers 400"
  elif ! grep -q "The IDE refused this call" "$WORK/out" "$WORK/err"; then
    fail "$call does not print the IDE's reason"
  elif ! grep -q "HTTP 400" "$WORK/err"; then
    fail "$call does not say the IDE answered HTTP 400 on stderr"
  fi
done

start_stub 200 '{"ok":true}'
for call in "${CALLS[@]}" "${LINK_CALLS[@]}"; do
  run_call "$call"
  code=$?
  if [ "$code" -ne 0 ]; then
    fail "$call exits $code when the IDE answers 200 ($(cat "$WORK/err"))"
  elif [ "$(cat "$WORK/out")" != '{"ok":true}' ]; then
    fail "$call prints '$(cat "$WORK/out")' instead of the IDE's answer"
  fi
done

kill "$STUB_PID" 2>/dev/null
wait "$STUB_PID" 2>/dev/null
STUB_PID=""
for call in "${CALLS[@]}" "${LINK_CALLS[@]}"; do
  run_call "$call"
  if [ $? -eq 0 ]; then
    fail "$call exits 0 when the IDE cannot be reached"
  fi
done

if [ "$FAILURES" -eq 0 ]; then
  echo "All ${#CALLS[@]} scripts pass, also through symlinks."
else
  echo "$FAILURES failure(s)."
  exit 1
fi
