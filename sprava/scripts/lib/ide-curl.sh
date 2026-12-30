# Sourced by the sprava scripts that call the IDE.

# ide_curl <curl arguments...>: curl with the access token of a protected Sprava. The token goes through
# a file descriptor, because every account on the machine can see the arguments of a program.
ide_curl() {
  if [ -n "${SPRAVA_TOKEN:-}" ]; then
    curl -H @<(printf 'Authorization: Bearer %s\n' "$SPRAVA_TOKEN") "$@"
  else
    curl "$@"
  fi
}
