# Sourced by the sprava-ide scripts.
# json_str <text>: the text escaped for a JSON string; line breaks and tabs become spaces.
json_str() { printf '%s' "$1" | tr '\n\r\t' '   ' | sed 's/\\/\\\\/g; s/"/\\"/g'; }
# json_text <string>: like json_str, but keeps the line breaks.
json_text() { printf '%s' "$1" | tr '\r\t' '  ' | sed 's/\\/\\\\/g; s/"/\\"/g' | awk 'NR > 1 { printf "\\n" } { printf "%s", $0 }'; }

# require_terminal: exits 1 when not run inside a Sprava IDE terminal.
require_terminal() {
  if [ -z "${SPRAVA_PORT:-}" ] || [ -z "${SPRAVA_TERMINAL_ID:-}" ]; then
    echo "${0##*/}: \$SPRAVA_PORT and \$SPRAVA_TERMINAL_ID must be set (run inside a Sprava IDE terminal)" >&2
    exit 1
  fi
}

# ide_curl <curl arguments...>: curl with the access token of a protected Sprava. The token goes through
# a file descriptor, because every account on the machine can see the arguments of a program.
ide_curl() {
  if [ -n "${SPRAVA_TOKEN:-}" ]; then
    curl -H @<(printf 'Authorization: Bearer %s\n' "$SPRAVA_TOKEN") "$@"
  else
    curl "$@"
  fi
}

# ide_request <curl arguments...>: sends one request to the Sprava IDE. On success prints the IDE's
# answer on stdout; when the IDE refuses the call (HTTP >= 400) or cannot be reached, prints the
# IDE's answer and the reason on stderr and returns 1.
ide_request() {
  local script="${0##*/}"
  local body_out http_code curl_status
  body_out=$(mktemp)

  if http_code=$(ide_curl -sS -o "$body_out" -w '%{http_code}' "$@"); then
    curl_status=0
  else
    curl_status=$?
  fi

  if [ "$curl_status" -ne 0 ]; then
    rm -f "$body_out"
    echo "$script: could not reach the Sprava IDE on port ${SPRAVA_PORT:-} (curl exit $curl_status)" >&2
    return 1
  elif [ "$http_code" -ge 400 ]; then
    cat "$body_out" >&2
    rm -f "$body_out"
    echo >&2
    echo "$script: IDE returned HTTP $http_code" >&2
    return 1
  else
    cat "$body_out"
    rm -f "$body_out"
    return 0
  fi
}
