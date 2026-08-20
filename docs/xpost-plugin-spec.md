# `xpost` — draft a post in your editor, review it in a terminal pane, send it yourself

## Goal

A small terminal plugin that lets me compose an x.com post in my `$EDITOR`, then
opens x.com's composer — pre-filled with that text — in a split pane inside my
terminal, where I read it over and click Post manually.

Explicitly **not** an auto-poster. A human sends the post. This keeps it within
X's terms of service and avoids all DOM-automation fragility.

## Dependencies

- [`terminal-browser`](https://github.com/zenbu-labs/terminal-browser) — a real
  Chromium browser rendered inside the terminal via the kitty graphics protocol.
  Install: `curl -fsSl https://terminal-browser.sh/install | bash`
- A terminal supporting the kitty graphics protocol (Ghostty, kitty, cmux,
  VS Code, others).
- `jq` — used only for URL-encoding.
- macOS or Linux.

## How it works

X exposes a public intent URL that opens the composer pre-populated:

```
https://x.com/intent/post?text=<url-encoded-text>
```

So the plugin never needs browser automation. It just builds that URL and hands
it to `terminal-browser open`.

Relevant `terminal-browser` CLI surface:

```
terminal-browser open <url>          # open browser at a url
terminal-browser --split right       # open in a split pane to the right
terminal-browser ls                  # list open browsers
terminal-browser action              # agent-browser-compatible automation CLI (not needed here)
```

## Behavior

1. Open a temp file in `$EDITOR` (default to `nvim` if unset).
2. If the user saved nothing, or only whitespace, abort quietly with a non-zero
   exit and no browser window.
3. Read the file, strip trailing newline, URL-encode it.
4. Open `https://x.com/intent/post?text=<encoded>` via `terminal-browser` in a
   split pane to the right of the focused pane.
5. Clean up the temp file.

Optionally support text passed as arguments to skip the editor:

```bash
xpost "quick one-liner"   # skips $EDITOR
xpost                      # opens $EDITOR
```

Also accept piped stdin when not a TTY: `echo "hi" | xpost`.

## Reference implementation

This is the shape, not necessarily the final code:

```bash
#!/usr/bin/env bash
set -euo pipefail

f=$(mktemp); trap 'rm -f "$f"' EXIT

if [ $# -gt 0 ]; then
  printf '%s' "$*" > "$f"
elif [ ! -t 0 ]; then
  cat > "$f"
else
  "${EDITOR:-nvim}" "$f"
fi

[ -s "$f" ] || { echo "xpost: nothing to post" >&2; exit 1; }

text=$(jq -rn --rawfile t "$f" '$t | sub("\n+$";"") | @uri')
terminal-browser open "https://x.com/intent/post?text=$text" --split right
```

## Notes and constraints

- **Authentication is per-browser.** terminal-browser runs on Electron with a
  persistent session, so cookies and localStorage survive restarts — but it does
  not inherit cookies from Chrome or Safari. The first run requires logging into
  x.com manually inside the terminal browser. Chrome extensions aren't supported
  yet, so no password-manager autofill on that first login; passkeys may not work
  at all in an offscreen-rendered Electron window, so plan on password + 2FA.
- `terminal-browser open` also accepts `--terminal-browser-session=<key>` for
  partitioning sessions, useful later if I want an alt-account variant.
- Don't use `terminal-browser action` for this. Its snapshot refs (`@e1`, `@e2`)
  are regenerated on every snapshot and invalidated on page change, and X's DOM
  shifts frequently. The intent URL is stable and supported.
- Character limits are not validated client-side; X handles that in the composer.

## Packaging as a herdr plugin

The upstream repo ships its own herdr plugin at
`herdr-plugin/` — use that directory's structure as the reference for manifest
format and action definitions. It defines a single `open-split` action, which is
close to what's needed here.

Install form should end up as:

```
herdr plugin install <user>/<repo>/herdr-plugin
```

## Possible follow-ups (out of scope for v1)

- Read replies and mentions back into the terminal using
  `terminal-browser action snapshot -i`, parsing the accessibility tree by role
  and label rather than by hardcoded ref.
- Thread support: split the draft on a delimiter and step through composer pages.
- A `--dry-run` flag that prints the constructed URL without opening anything.
