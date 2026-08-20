#!/usr/bin/env bash
# Install-time check. Runs as the manifest's [[build]] step.
#
# This CHECKS for the dependencies; it never installs them. Installing software on
# someone's machine as a side effect of adding a herdr plugin is not a thing a plugin
# should do quietly, and herdr does not sandbox what a build step runs — the restraint
# has to come from here.
#
# It also always exits 0. A missing dependency is worth hearing about at install time
# rather than at the first keypress, but it is not a reason to fail the install.
set -uo pipefail

source "$(dirname "${BASH_SOURCE[0]:-$0}")/lib.sh"

missing=0

tb="$(resolve_terminal_browser)"
if [ -n "$tb" ]; then
  printf 'herdr-x: found %s\n' "$tb"
else
  missing=1
  cat <<'EOF'
herdr-x: `terminal-browser` is not on PATH.

The plugin is installed and will work as soon as it is. Install it with:

  curl -fsSl https://terminal-browser.sh/install | bash

It also needs a terminal that speaks the kitty graphics protocol (Ghostty, kitty,
cmux, VS Code, and others).
EOF
fi

if command -v jq >/dev/null 2>&1; then
  printf 'herdr-x: found %s\n' "$(command -v jq)"
else
  cat <<'EOF'

herdr-x: `jq` is not on PATH. It is only used to URL-encode the draft, and there is a
built-in fallback, so this is optional — installing jq just makes the composer URL
readable rather than fully percent-encoded.
EOF
fi

[ "$missing" -eq 0 ] && printf 'herdr-x: ready. Bind `herdr-x.compose` to a key — see the README.\n'

exit 0
