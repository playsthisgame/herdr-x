#!/usr/bin/env bash
# Launcher for the `compose` action (bind to e.g. prefix+x): opens the composer in a
# split pane beside the current work.
#
# herdr actions run a command — there is no declarative "open this pane" field — so this
# shells out to the herdr CLI via $HERDR_BIN_PATH, which herdr injects into the action's
# environment. The `herdr` on PATH is the fallback for running this script by hand.
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

args=(
  plugin pane open
  --plugin herdr-x
  --entrypoint composer
  --placement split
  --direction right
  --focus
)

# Without this the editor opens in the plugin root instead of the project the user was
# looking at — see plugin_target_cwd.
cwd="$(plugin_target_cwd)"
[ -n "$cwd" ] && args+=(--cwd "$cwd")

exec "${HERDR_BIN_PATH:-herdr}" "${args[@]}"
