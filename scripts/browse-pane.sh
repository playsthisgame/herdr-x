#!/usr/bin/env bash
# The command herdr runs inside the browser tab. Renders terminal-browser into the pane
# it is given rather than splitting again — herdr already made the pane.
#
# The URL arrives in HERDR_X_URL, set by the launcher through `pane open --env`, so the
# tab can be pointed anywhere (the sign-in flow, a profile) without a second entrypoint.
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)

args=(--here)
[ -n "${HERDR_X_URL:-}" ] && args+=("$HERDR_X_URL")

"$root/bin/x" "${args[@]}"
status=$?

# A pane that dies instantly takes its error message with it, and a missing
# terminal-browser is exactly the failure worth reading.
if [ "$status" -ne 0 ]; then
  printf '\nherdr-x: x exited with status %s. Press any key to close.\n' "$status"
  read -r -n 1 -s || sleep 30
fi

exit "$status"
