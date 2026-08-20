#!/usr/bin/env bash
# Launcher for the `browse-tab` action: x.com in its own full-width tab.
#
# Worth having as well as the split because x.com's layout is responsive — a narrow
# split collapses the signed-out page into a signup wall with the sign-in link pushed
# out of view, so signing in wants the full width.
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

args=(
  plugin pane open
  --plugin herdr-x
  --entrypoint browser
  --placement tab
  --focus
)

cwd="$(plugin_target_cwd)"
[ -n "$cwd" ] && args+=(--cwd "$cwd")

exec "${HERDR_BIN_PATH:-herdr}" "${args[@]}"
