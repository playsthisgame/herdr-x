#!/usr/bin/env bash
# Launcher for the `compose` action: opens the composer as a popup over the current
# layout — write, save, quit, and the popup is gone.
#
# herdr actions run a command — there is no declarative "open this pane" field — so this
# shells out to the herdr CLI via $HERDR_BIN_PATH, which herdr injects into the action's
# environment. The `herdr` on PATH is the fallback for running this script by hand.
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

# No --placement here on purpose: the manifest declares the composer as a popup with a
# size, and herdr only honours width/height for a manifest-declared popup. Popups also
# target the active pane, so there is no --target-pane or --direction to pass.
args=(
  plugin pane open
  --plugin herdr-x
  --entrypoint composer
  --focus
)

# Without this the editor opens in the plugin root instead of the project the user was
# looking at — see plugin_target_cwd.
cwd="$(plugin_target_cwd)"
[ -n "$cwd" ] && args+=(--cwd "$cwd")

exec "${HERDR_BIN_PATH:-herdr}" "${args[@]}"
