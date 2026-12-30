#!/bin/bash
# Runs every sprava-ide helper script, and the sprava scripts that call the IDE, against a stub IDE Server and checks that an IDE refusal
# makes the script fail with the IDE's reason, and that a success keeps the script's output.
# usage: bash tests/sprava-ide-scripts.test.sh   (needs node and curl)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SCRIPTS="$ROOT/sprava-ide/skills/sprava-ide/scripts"
WORK=$(mktemp -d)
STUB_PID=""
trap 'if [ -n "$STUB_PID" ]; then kill "$STUB_PID" 2>/dev/null; fi; rm -rf "$WORK"' EXIT

cat > "$WORK/stub.js" <<'JS'
const http = require('http');
const { writeFileSync } = require('fs');
const [status, body, requestFile] = [Number(process.argv[2]), process.argv[3], process.argv[4]];
const server = http.createServer((request, response) => {
  let received = '';
  request.on('data', (chunk) => (received += chunk));
  request.on('end', () => {
    writeFileSync(`${requestFile}-access`, request.headers.authorization ?? 'none');
    writeFileSync(requestFile, `${request.method} ${request.url} ${received}`.trim());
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
  node "$WORK/stub.js" "$1" "$2" "$WORK/request" > "$WORK/port" &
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
  "become-coordinator.sh"
  "get-graph.sh"
  "send-to-node.sh allow S1 Q3"
  "add-node.sh task T-2 1"
  "add-node.sh session Research"
  "remove-node.sh S1"
  "set-node-dependency.sh S1 T-2:1"
  "set-node-dependency.sh S1 T-2:1 remove"
  "start-node.sh T-2:1"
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

# Each call, and the request the IDE must get for it.
expect_request() {
  local expected="$1"
  shift
  SPRAVA_PORT="$PORT" SPRAVA_TERMINAL_ID=term-1 "$SCRIPTS/$1" "${@:2}" > /dev/null 2> "$WORK/err"
  if [ "$(sed 's/%3a/%3A/g' "$WORK/request")" != "$expected" ]; then
    fail "$* sends '$(cat "$WORK/request")' instead of '$expected'"
  fi
}
COORDINATOR=/api/terminals/term-1/coordinator
expect_request "POST $COORDINATOR {}" become-coordinator.sh
expect_request "GET $COORDINATOR" get-graph.sh
expect_request "POST $COORDINATOR/messages {\"nodeId\": \"S1\", \"text\": \"Say \\\"hi\\\"\\nnow\"}" \
  send-to-node.sh message S1 $'Say "hi"\nnow'
expect_request "POST $COORDINATOR/messages {\"nodeId\": \"S1\", \"fromDeveloper\": true, \"text\": \"Go on\"}" \
  send-to-node.sh message S1 "Go on" --from-developer
expect_request "POST $COORDINATOR/answers {\"nodeId\": \"S1\", \"requestId\": \"Q3\", \"decision\": \"allow\"}" \
  send-to-node.sh allow S1 Q3
expect_request "POST $COORDINATOR/answers {\"nodeId\": \"S1\", \"fromDeveloper\": true, \"requestId\": \"Q3\", \"decision\": \"deny\", \"reason\": \"Not now\"}" \
  send-to-node.sh deny S1 Q3 "Not now" --from-developer
expect_request "POST $COORDINATOR/answers {\"nodeId\": \"S1\", \"requestId\": \"Q4\", \"decision\": \"answer\", \"answers\": [\"Blue\", \"S, L\"]}" \
  send-to-node.sh answer S1 Q4 Blue "S, L"
for wrong in "message S1" "allow S1 Q3 yes" "answer S1 Q4" "always S1 Q3"; do
  # shellcheck disable=SC2086
  if SPRAVA_PORT="$PORT" SPRAVA_TERMINAL_ID=term-1 "$SCRIPTS/send-to-node.sh" $wrong 2> /dev/null; then
    fail "send-to-node.sh takes '$wrong'"
  fi
done
expect_request "POST $COORDINATOR/nodes {\"kind\": \"task\", \"taskId\": \"T-2\"}" add-node.sh task T-2
expect_request "POST $COORDINATOR/nodes {\"kind\": \"task\", \"taskId\": \"T-2:P-1\"}" \
  add-node.sh task T-2 P-1
expect_request "POST $COORDINATOR/nodes {\"kind\": \"session\", \"name\": \"Say \\\"hi\\\"\"}" \
  add-node.sh session 'Say "hi"'
expect_request "POST $COORDINATOR/nodes {\"kind\": \"session\", \"name\": \"Two lines\"}" \
  add-node.sh session $'Two\nlines'
if SPRAVA_PORT="$PORT" SPRAVA_TERMINAL_ID=term-1 "$SCRIPTS/add-node.sh" session Two words 2> /dev/null; then
  fail "add-node.sh takes a name that was not quoted"
fi
expect_request "DELETE $COORDINATOR/nodes?nodeId=T-2%3AP-1" remove-node.sh T-2:P-1
expect_request "POST $COORDINATOR/dependencies {\"nodeId\": \"S1\", \"waitsFor\": \"T-2:P-1\"}" \
  set-node-dependency.sh S1 T-2:P-1
expect_request "DELETE $COORDINATOR/dependencies?nodeId=S1&waitsFor=T-2%3AP-1" \
  set-node-dependency.sh S1 T-2:P-1 remove
expect_request "POST $COORDINATOR/starts {\"nodeId\": \"T-2:P-1\"}" start-node.sh T-2:P-1
expect_request "POST $COORDINATOR/starts {\"nodeId\": \"S1\", \"input\": \"Say \\\"hi\\\"\"}" \
  start-node.sh S1 'Say "hi"'
if SPRAVA_PORT="$PORT" SPRAVA_TERMINAL_ID=term-1 "$SCRIPTS/start-node.sh" S1 Two words 2> /dev/null; then
  fail "start-node.sh takes a text that was not quoted"
fi

# The access token reaches the IDE when there is one, and is in no program's arguments. A stand-in
# curl writes down the arguments it gets.
mkdir -p "$WORK/curl"
cat > "$WORK/curl/curl" <<SH
#!/bin/bash
printf '%s\n' "\$@" >> "$WORK/curl-arguments"
exec "$(command -v curl)" "\$@"
SH
chmod +x "$WORK/curl/curl"
printf -- '- [ ] Step\n' > "$WORK/body.md"
SPRAVA_CALLS=(
  "$ROOT/sprava/skills/adding-subtask-via-ide/scripts/add-subtask.sh --issue T-1 --title Title --body-file $WORK/body.md"
  "$ROOT/sprava/skills/managing-checklist-via-ide/scripts/manage-checklist.sh set-checklist --issue T-1 --content-file $WORK/body.md"
)
expect_access() {
  local expected="$1" call="$2"
  rm -f "$WORK/request-access"
  if ! PATH="$WORK/curl:$PATH" run_call "$call"; then
    fail "$call fails with the token '${SPRAVA_TOKEN:-}' ($(cat "$WORK/err"))"
  elif [ "$(cat "$WORK/request-access")" != "$expected" ]; then
    fail "$call sends the access '$(cat "$WORK/request-access")' instead of '$expected'"
  fi
}
for call in "${CALLS[@]}" "${SPRAVA_CALLS[@]}"; do
  SPRAVA_TOKEN=secret-token expect_access "Bearer secret-token" "$call"
  SPRAVA_TOKEN='' expect_access none "$call"
done
if [ ! -s "$WORK/curl-arguments" ]; then
  fail "no call went through the stand-in curl"
elif grep -q secret-token "$WORK/curl-arguments"; then
  fail "the access token is in curl's arguments, which every account can see"
fi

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
