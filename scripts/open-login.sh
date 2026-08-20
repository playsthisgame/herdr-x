#!/usr/bin/env bash
# Launcher for the `login` action: x.com's sign-in flow, full width, in its own tab.
#
# terminal-browser keeps a persistent session of its own and inherits nothing from
# Chrome or Safari, so signing in is a real step on every new machine. Going straight to
# the flow avoids the signed-out landing page, which under a narrow pane offers signup
# and hides sign-in.
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

args=(
  plugin pane open
  --plugin herdr-x
  --entrypoint browser
  --placement tab
  --focus
  --env "HERDR_X_URL=https://x.com/i/flow/login"
)

cwd="$(plugin_target_cwd)"
[ -n "$cwd" ] && args+=(--cwd "$cwd")

exec "${HERDR_BIN_PATH:-herdr}" "${args[@]}"
