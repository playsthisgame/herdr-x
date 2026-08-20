# herdr-x

Draft an x.com post in your `$EDITOR`, review it in a browser split inside your
terminal, and click Post yourself.

A [herdr](https://github.com/playsthisgame/herdr) plugin. Hit a key, a pane opens with
your editor in it. Write the post, save, quit — x.com's composer opens in a split beside
you, pre-filled with what you wrote. You read it over one last time and send it.

**It is not an auto-poster.** A human clicks Post, every time. There is no browser
automation and no API call: the plugin builds x.com's public
`https://x.com/intent/post?text=…` intent URL and hands it to a browser. That keeps it
inside X's terms of service and out of reach of DOM changes.

## Requirements

- [herdr](https://github.com/playsthisgame/herdr) 0.8.0 or newer
- [terminal-browser](https://github.com/zenbu-labs/terminal-browser) — a real Chromium
  rendered in the terminal:
  ```bash
  curl -fsSl https://terminal-browser.sh/install | bash
  ```
- A terminal that speaks the kitty graphics protocol — Ghostty, kitty, cmux, VS Code,
  among others
- macOS or Linux
- `jq`, optional — it makes the composer URL readable; there is a built-in fallback

## Install

```bash
herdr plugin install playsthisgame/herdr-x
```

The install runs a dependency check that reports anything missing. It never installs
anything itself, and never fails the install over a missing dependency — installing the
plugin before terminal-browser is a fine order to do things in.

Then bind the actions to keys in `~/.config/herdr/config.toml`:

```toml
[[keys.command]]
key = "prefix+alt+x"
type = "plugin_action"
command = "herdr-x.compose"
description = "compose an x.com post in a split"

[[keys.command]]
key = "prefix+alt+t"
type = "plugin_action"
command = "herdr-x.compose-tab"
description = "compose an x.com post in a tab"
```

Reload with `herdr server reload-config`.

The keys are yours to choose — the plugin only exposes the two action ids. `prefix+x`
would be the obvious mnemonic but herdr binds it to close-pane by default, hence the
`alt`.

To hack on it locally instead, clone the repo and `herdr plugin link .`.

## First run

terminal-browser keeps its own persistent session and does **not** inherit cookies from
Chrome or Safari, so the first composer that opens will ask you to log in to x.com
inside it. Cookies survive restarts after that, so it is a one-time step.

Two things to know before that first login: Chrome extensions are not supported yet, so
your password manager will not autofill, and passkeys may not work at all in an
offscreen-rendered Electron window. Plan on password + 2FA.

## Actions

| Action | What it does |
| --- | --- |
| `herdr-x.compose` | Open the composer in a split pane beside your work |
| `herdr-x.compose-tab` | Open the composer in its own tab |

Both open in the directory of the pane you were focused on, so your editor's
project-local config applies.

Fire one without a keybinding:

```bash
herdr plugin action invoke compose --plugin herdr-x
```

## From a shell

The composer pane is a thin wrapper around `bin/xpost`, which works on its own:

```bash
xpost                    # compose in $EDITOR
xpost "quick one-liner"  # skip the editor
echo "hi" | xpost        # read the draft from stdin
```

Put it on your `PATH` if you want it there:

```bash
ln -s "$(herdr plugin list --json | jq -r '.result.plugins[]
  | select(.plugin_id == "herdr-x") | .plugin_root')/bin/xpost" ~/.local/bin/xpost
```

Quitting the editor without saving, or saving only whitespace, aborts quietly with a
non-zero exit and no browser window. That is how you cancel a post.

## Configuration

Everything is optional. See [`config.example.toml`](config.example.toml):

```bash
cp config.example.toml "$(herdr plugin config-dir herdr-x)/config.toml"
```

| Key | Default | Notes |
| --- | --- | --- |
| `editor` | `$VISUAL`, `$EDITOR`, then nvim/vim/vi/nano | A command line, so `"code -w"` works |
| `terminal_browser_path` | found on `PATH` | For installs the pane's `PATH` cannot see |
| `split` | `"right"` | Which way the browser splits off |
| `session` | none | terminal-browser session key — post from an alt account without logging the main one out |

`editor` is worth setting even when `$EDITOR` is correct in your shell. A herdr pane
inherits the environment of the shell that started herdr's *server*, not your
interactive shell, so `$EDITOR` is frequently unset in there. The same goes for
`terminal_browser_path` and an install under `~/.local/bin`.

## How it works

```
action  →  herdr opens a pane  →  bin/xpost  →  $EDITOR on a temp file
                                       ↓
                     https://x.com/intent/post?text=<url-encoded draft>
                                       ↓
                       terminal-browser open <url> --split right
                                       ↓
                              you read it and click Post
```

The pane exists for one reason: a herdr action's command is run by the herdr server with
no tty, so `$EDITOR` cannot run there. The action opens a pane; the pane runs the editor.

The draft lives in a temp directory that is removed when `xpost` exits, whichever way it
exits.

## Not doing

- **Posting for you.** Out of scope permanently, not a v1 cut.
- **`terminal-browser action`.** Its snapshot refs (`@e1`, `@e2`) are regenerated on
  every snapshot and invalidated on page change, and X's DOM shifts often. The intent URL
  is stable and supported.
- **Character-count validation.** X does that in the composer, against its own current
  rules.

Possible later: threads split on a delimiter, and reading replies and mentions back into
the terminal.

The original design notes are in [`docs/xpost-plugin-spec.md`](docs/xpost-plugin-spec.md).

## License

MIT — see [LICENSE](LICENSE).
