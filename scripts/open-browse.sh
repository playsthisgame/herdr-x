#!/usr/bin/env bash
# Launcher for the `browse` action — the plugin's primary one. Opens x.com in a
# terminal-browser split beside the current work.
#
# Unlike the composer, this does not go through a herdr pane: terminal-browser does its
# own splitting, so the action can run it directly. That also means no tty is needed,
# which is fine because nothing here is interactive.
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)

exec "$root/bin/x"
