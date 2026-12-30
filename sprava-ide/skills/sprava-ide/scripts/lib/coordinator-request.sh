# Sourced by the scripts that change the current coordinator's graph. Each prints the whole graph.
source "$(cd -P "$(dirname "${BASH_SOURCE[0]}")" && pwd)/ide-request.sh"

coordinator_url() {
  printf 'http://localhost:%s/api/terminals/%s/coordinator%s' "$SPRAVA_PORT" "$SPRAVA_TERMINAL_ID" "$1"
}

# coordinator_request <method> <path under the coordinator> [json body]
coordinator_request() {
  require_terminal
  ide_request -X "$1" "$(coordinator_url "$2")" -H "Content-Type: application/json" -d "${3:-{\}}"
}

# coordinator_delete <path under the coordinator> <query field=value>...
coordinator_delete() {
  require_terminal
  local path="$1" field
  shift
  local query=()
  for field in "$@"; do
    query+=(--data-urlencode "$field")
  done
  ide_request -G -X DELETE "$(coordinator_url "$path")" "${query[@]}"
}
