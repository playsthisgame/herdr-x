#!/usr/bin/env bash
# Launcher for the `browse` action — the plugin's primary one. Opens x.com in a split
# beside the current work.
#
# The pane itself is opened by bin/x, which asks herdr to spawn it (see herdr_pane_open
# in lib.sh: letting terminal-browser do the split leaves the launch command echoed in
# the new pane, because its herdr adapter types that command into the pane's shell).
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)

exec "$root/bin/x"
