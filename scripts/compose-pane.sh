#!/usr/bin/env bash
# The command herdr runs inside the composer pane: a tty for $EDITOR, which is the one
# thing a herdr action's own command cannot provide.
#
# All of the real work is bin/xpost — the same script a user can run from a shell. This
# wrapper exists to keep the pane on screen when something goes wrong, since a pane that
# closes instantly takes its error message with it.
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)

"$root/bin/xpost"
status=$?

# Success (the browser is up) and "nothing to post" (the draft was cancelled) both mean
# the user is done here; anything else is a message worth reading.
if [ "$status" -ne 0 ] && [ "$status" -ne 1 ]; then
  printf '\nherdr-x: xpost exited with status %s. Press any key to close.\n' "$status"
  read -r -n 1 -s || sleep 30
fi

exit "$status"
