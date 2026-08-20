# herdr-x

Read x.com in a pane beside your work, and draft posts in your `$EDITOR` when you have
something to say.

A [herdr](https://herdr.dev) plugin. Hit a key and x.com opens in a real browser split
to the right — the timeline, a profile, a search, whatever you point it at. Hit another
and your editor opens on an empty draft; save and quit, and x.com's composer comes up
pre-filled with what you wrote.

**It never posts for you.** A human clicks Post, every time. There is no browser
automation and no API call: reading is a browser rendered in your terminal, and posting
builds x.com's public `https://x.com/intent/post?text=…` intent URL. That keeps it
inside X's terms of service and out of reach of DOM changes.

## See it in action

![herdr-x: browsing x.com in a terminal split and composing a post](https://raw.githubusercontent.com/playsthisgame/herdr-x/main/assets/demo.gif)

<sub>[Full-quality MP4](https://raw.githubusercontent.com/playsthisgame/herdr-x/main/assets/demo.mp4)</sub>

## Requirements

- [herdr](https://herdr.dev) 0.8.0 or newer — `brew install herdr`
- [terminal-browser](https://github.com/zenbu-labs/terminal-browser) — a real Chromium
  rendered in the terminal:
  ```bash
  curl -fsSl https://terminal-browser.sh/install | bash
  ```
- A terminal that speaks the kitty graphics protocol — Ghostty, kitty, cmux, VS Code,
  among others. Terminal.app will not render the browser.
- macOS or Linux
- `jq`, optional — it makes URLs readable; there is a built-in fallback

## Install

```bash
herdr plugin install playsthisgame/herdr-x
```

The install runs a dependency check that reports anything missing. It never installs
anything itself, and never fails the install over a missing dependency — installing the
plugin before terminal-browser is a fine order to do things in.

Then bind the actions you want in `~/.config/herdr/config.toml`:

```toml
[[keys.command]]
key = "prefix+alt+x"
type = "plugin_action"
command = "herdr-x.browse"
description = "open x.com in a split"

[[keys.command]]
key = "prefix+alt+p"
type = "plugin_action"
command = "herdr-x.compose"
description = "draft an x.com post"
```

Reload with `herdr server reload-config`. The keys are yours to choose — the plugin only
exposes the action ids. `prefix+x` would be the obvious mnemonic but herdr binds it to
close-pane by default, hence the `alt`.

To hack on it locally instead, clone the repo and `herdr plugin link .`. That replaces
an installed copy of the same id; `herdr plugin unlink herdr-x` and reinstall to go back.

## Signing in

terminal-browser keeps its own persistent session and inherits **no** cookies from Chrome
or Safari, so signing in is a real one-time step on every machine.

Do it through the `login` action, or:

```bash
x --login
```

Both open x.com's sign-in flow at full width, deliberately. Do not start from the post
composer while signed out: x.com serves a signup wall there, and in a narrow split the
sign-in link is pushed out of view entirely, which reads as "there is no sign-in option."
Full width and the real flow avoid both problems.

Two more things about that first login: extensions are not supported yet, so your
password manager will not autofill, and passkeys may not work at all in an
offscreen-rendered Electron window. Plan on password + 2FA. Cookies survive restarts
afterward.

## Actions

| Action | What it does |
| --- | --- |
| `herdr-x.browse` | x.com in a split beside your work — **the default** |
| `herdr-x.browse-tab` | x.com full width in its own tab |
| `herdr-x.login` | x.com's sign-in flow, full width |
| `herdr-x.compose` | Draft a post in an `$EDITOR` **popup**, then open the composer pre-filled |
| `herdr-x.compose-tab` | The same, from a full tab instead of a popup |

Fire one without a keybinding:

```bash
herdr plugin action invoke browse --plugin herdr-x
```

The composer opens in the directory of the pane you were focused on, so your editor's
project-local config applies.

### What composing feels like

`compose` opens your editor in a popup over the current layout — no pane, no resized
split, and it is gone the moment you quit. Write, `:wq`, done.

Where the post goes next depends on what is already on screen. If a browser is running
in this herdr tab, the composer opens as **a new tab inside it** — no second pane and no
layout change. Only when there is no browser here does it open one.

The draft is copied to your clipboard on every post, before anything opens. If the
composer ever fails to pre-fill, the text is one paste away rather than lost with the
popup.

## From a shell

Both commands work on their own, outside herdr:

```bash
x                        # the timeline (or the sign-in page, when signed out)
x @jack                  # a profile
x notifications          # any x.com section by name: explore, messages, bookmarks…
x claude code plugin     # a search
x -s claude              # force a search for something that looks like a handle
x https://x.com/i/lists/1  # a URL, as given
x --login                # the sign-in flow, full width
x --here                 # render in this pane instead of splitting

x post "hello"           # hand off to xpost
xpost                    # compose in $EDITOR
xpost "quick one-liner"  # skip the editor
echo "hi" | xpost        # draft from stdin
```

A bare word is treated as a handle when it could be one — 1–15 characters of letters,
digits and underscore — and as a search otherwise. `-s` forces the search reading.

Quitting the editor without saving, or saving only whitespace, aborts quietly with a
non-zero exit and no browser window. That is how you cancel a post.

Put them on your `PATH` if you want them there:

```bash
root=$(herdr plugin list --json | jq -r '.result.plugins[]
  | select(.plugin_id == "herdr-x") | .plugin_root')
ln -s "$root/bin/x" "$root/bin/xpost" ~/.local/bin/
```

## Configuration

Everything is optional. See [`config.example.toml`](config.example.toml):

```bash
cp config.example.toml "$(herdr plugin config-dir herdr-x)/config.toml"
```

| Key | Default | Notes |
| --- | --- | --- |
| `home` | `https://x.com/home` | Where a bare `x` lands — a list or a profile works too |
| `editor` | `$VISUAL`, `$EDITOR`, then nvim/vim/vi/nano | A command line, so `"code -w"` works |
| `terminal_browser_path` | found on `PATH` | For installs the pane's `PATH` cannot see |
| `split` | `"right"` | Which way the browser splits off |
| `session` | none | terminal-browser session key — browse as an alt account without logging the main one out |

`editor` is worth setting even when `$EDITOR` is correct in your shell. A herdr pane
inherits the environment of the shell that started herdr's *server*, not your
interactive shell, so `$EDITOR` is frequently unset in there. The same goes for
`terminal_browser_path` and an install under `~/.local/bin`.

If you set `session`, sign in under that key — a login in another session does not
carry over.

## How it works

herdr opens the pane and spawns the browser into it directly:

```
browse  →  herdr plugin pane open --entrypoint browser --placement split
                                        ↓
                       terminal-browser renders into that pane
```

Letting terminal-browser do its own splitting also works, and is the fallback when herdr
cannot serve the request — but its herdr adapter splits the pane and then calls
`herdr pane run`, which *types* the launch command into the new pane's shell. The shell
echoes it, so every launch leaves `open https://x.com/home --split-dir=right
--parent-tty=/dev/ttys000` sitting on screen. Spawning the pane ourselves skips the
shell.

The composer needs a pane for a different reason: a herdr action's command runs under
the herdr server with no tty, so `$EDITOR` cannot run there at all. It gets a popup,
which costs nothing in the layout:

```
compose  →  herdr opens a popup  →  $EDITOR on a temp file
                                         ↓
                              draft → clipboard
                                         ↓
                    https://x.com/intent/post?text=<url-encoded draft>
                                         ↓
              a browser is in this tab?  →  yes: new tab inside it
                                         →  no:  open one in a split
                                         ↓
                                you read it and click Post
```

One browser entrypoint serves all three placements — split, tab, and the full-width
sign-in flow — because `pane open --placement` overrides what the manifest declares. It
always renders into the pane herdr hands it rather than splitting again.

The draft lives in a temp directory that is removed when `xpost` exits, whichever way it
exits.

## Not doing

- **Posting for you.** Out of scope permanently, not a v1 cut.
- **`terminal-browser action`.** Its snapshot refs (`@e1`, `@e2`) are regenerated on
  every snapshot and invalidated on page change, and X's DOM shifts often. Public URLs
  are stable and supported.
- **Character-count validation.** X does that in the composer, against its own current
  rules.

Possible later: threads split on a delimiter, and reading replies and mentions back into
the terminal.

The original design notes are in [`docs/xpost-plugin-spec.md`](docs/xpost-plugin-spec.md);
the plugin has since grown browsing as its primary use.

## License

MIT — see [LICENSE](LICENSE).
