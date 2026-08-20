# Shared helpers for herdr-x. Sourced, not executed.
#
# Used by bin/x and bin/xpost (which a user can run straight from a shell) as well as by
# the herdr action launchers, so nothing in here may assume it is running under herdr.

# Directory holding this plugin's user config. herdr exports HERDR_PLUGIN_CONFIG_DIR
# into plugin processes; outside herdr we fall back to the path herdr would have used,
# so `x` from a plain shell reads the same settings as the pane.
herdr_x_config_dir() {
  printf '%s' "${HERDR_PLUGIN_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/herdr/plugins/config/herdr-x}"
}

# cfg_get <key> — print a string value from config.toml, or nothing.
#
# Read with sed rather than a TOML parser: this is a handful of flat scalars, and
# depending on a parser to read the file that tells us which dependencies are missing
# would be its own dependency problem. Values are quoted strings on their own line.
cfg_get() {
  local key="$1" file value
  file="$(herdr_x_config_dir)/config.toml"
  [ -r "$file" ] || return 0
  value=$(sed -n "s/^[[:space:]]*$key[[:space:]]*=[[:space:]]*\"\([^\"]*\)\".*/\1/p" "$file" | tail -n 1)
  # Expand a leading ~ so the file can be written the way a user would type it.
  case "$value" in "~/"*) value="$HOME/${value#\~/}" ;; esac
  printf '%s' "$value"
}

# Print the path to a terminal-browser binary, or nothing.
#
# Checked in order of authority: explicit override, PATH, then the locations the
# documented installer uses. The fallbacks matter because a herdr pane inherits the
# PATH of the shell that started herdr's *server*, not the interactive shell that
# installed anything — so "installed but invisible" is a normal state to be in.
resolve_terminal_browser() {
  local candidate

  candidate="$(cfg_get terminal_browser_path)"
  if [ -n "$candidate" ] && [ -x "$candidate" ]; then
    printf '%s' "$candidate"
    return 0
  fi

  if candidate=$(command -v terminal-browser 2>/dev/null) && [ -n "$candidate" ]; then
    printf '%s' "$candidate"
    return 0
  fi

  for candidate in \
    "$HOME/.local/bin/terminal-browser" \
    "$HOME/.terminal-browser/bin/terminal-browser" \
    "/opt/homebrew/bin/terminal-browser" \
    "/usr/local/bin/terminal-browser"; do
    if [ -x "$candidate" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done
}

# Print the editor to compose in, as a shell word list ("code -w" and friends are
# valid). Order: explicit config, $VISUAL, $EDITOR, then whatever is installed. A pane
# started by the herdr server often has neither VISUAL nor EDITOR set, which is why the
# config key and the final search exist.
resolve_editor() {
  local candidate

  candidate="$(cfg_get editor)"
  if [ -n "$candidate" ]; then
    printf '%s' "$candidate"
    return 0
  fi

  for candidate in "${VISUAL:-}" "${EDITOR:-}"; do
    if [ -n "$candidate" ]; then
      printf '%s' "$candidate"
      return 0
    fi
  done

  for candidate in nvim vim vi nano; do
    if command -v "$candidate" >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
}

# url_encode — percent-encode stdin for use in a query string.
#
# jq is the documented dependency and produces the readable form. The od fallback
# encodes every byte, which is uglier but just as valid, and keeps a draft with an
# emoji in it from being mangled on a machine without jq.
url_encode() {
  if command -v jq >/dev/null 2>&1; then
    jq -sRr '@uri'
  else
    od -An -tx1 -v | tr -d ' \n' | sed 's/../%&/g'
  fi
}

# The page browsing starts on. x.com/home is the timeline when signed in and the
# sign-in page when not, which is exactly the behaviour you want from both states.
x_home_url() {
  local home
  home="$(cfg_get home)"
  printf '%s' "${home:-https://x.com/home}"
}

# x_target_url <arg>... — turn command-line arguments into an x.com URL.
#
#   (nothing)        the configured home
#   https://…        used as given
#   @jack | jack     a profile — x.com's own section names (home, explore,
#                    notifications, messages, bookmarks) fall out of this for free,
#                    since they are paths on the same domain
#   /i/flow/login    any explicit path
#   two or more words, or anything that cannot be a handle, becomes a search
x_target_url() {
  local target="$*"

  if [ -z "$target" ]; then
    x_home_url
    return 0
  fi

  case "$target" in
    http://* | https://*)
      printf '%s' "$target"
      return 0
      ;;
    /*)
      printf 'https://x.com%s' "$target"
      return 0
      ;;
    @*)
      printf 'https://x.com/%s' "${target#@}"
      return 0
      ;;
  esac

  # An X handle is 1-15 characters of letters, digits and underscore. Anything else the
  # user typed was meant as words, not a destination.
  if [ $# -eq 1 ] && printf '%s' "$target" | grep -qE '^[A-Za-z0-9_]{1,15}$'; then
    printf 'https://x.com/%s' "$target"
    return 0
  fi

  x_search_url "$target"
}

# x_search_url <words>… — x.com's search results for a query.
x_search_url() {
  local encoded
  encoded=$(printf '%s' "$*" | url_encode)
  printf 'https://x.com/search?q=%s&src=typed_query' "$encoded"
}

# Print the install instructions for a missing terminal-browser and exit non-zero.
# Shared so the composer pane and the browser say the same thing.
require_terminal_browser() {
  local tb
  tb="$(resolve_terminal_browser)"
  if [ -n "$tb" ]; then
    printf '%s' "$tb"
    return 0
  fi

  cat >&2 <<EOF
herdr-x: could not find the \`terminal-browser\` binary.

This plugin opens terminal-browser; it does not bundle it. Install it with:

  curl -fsSl https://terminal-browser.sh/install | bash

Already installed? A herdr pane inherits the PATH of the shell that started herdr's
server, not your interactive shell, so an install under a directory your profile adds
to PATH can be invisible here. Point at it directly instead:

  echo 'terminal_browser_path = "'"\$(command -v terminal-browser || echo /path/to/terminal-browser)"'"' \\
    >> "$(herdr_x_config_dir)/config.toml"
EOF
  return 127
}

# herdr_pane_open <url> <direction> — open the browser in a herdr-spawned split.
#
# Why this exists instead of just letting terminal-browser split: its herdr adapter
# splits the pane and then calls `herdr pane run`, which TYPES the command into the new
# pane's interactive shell. The shell echoes what it was sent, so every launch leaves
#
#   open https://x.com/home --split-dir=right --parent-tty=/dev/ttys000
#
# sitting in the pane. Asking herdr to spawn the pane with the browser as its command
# skips the shell entirely, and nothing is echoed.
#
# Returns non-zero without doing anything when herdr cannot serve the request — not
# running under herdr, no herdr binary, or this plugin not registered with it — so the
# caller can fall back to terminal-browser's own splitter.
herdr_pane_open() {
  local url="$1" direction="$2" bin
  local args=()

  bin="${HERDR_BIN_PATH:-}"
  [ -n "$bin" ] || bin=$(command -v herdr 2>/dev/null) || return 1

  args=(
    plugin pane open
    --plugin herdr-x
    --entrypoint browser
    --placement split
    --direction "$direction"
    --focus
    --env "HERDR_X_URL=$url"
  )

  # Split the pane the caller is sitting in when we know it; otherwise let herdr use
  # whatever it has focused (which is the right answer for an action launcher, where
  # this variable is not set because the command runs under the server).
  [ -n "${HERDR_PANE_ID:-}" ] && args+=(--target-pane "$HERDR_PANE_ID")

  "$bin" "${args[@]}" >/dev/null 2>&1
}

# tb_open <url> <placement> — open a URL in terminal-browser and replace this process.
#
# placement is "split" (a new pane beside the caller, the usual case) or "here" (render
# in the pane we are already running in, which is how the tab entrypoint fills its tab).
tb_open() {
  local url="$1" placement="${2:-split}" tb split session
  local args=()

  tb="$(require_terminal_browser)" || exit $?

  args=(open "$url")

  if [ "$placement" = "split" ]; then
    # terminal-browser performs this split itself; herdr is not involved.
    split="$(cfg_get split)"
    args+=(--split "${split:-right}")
  fi

  # terminal-browser partitions cookies and localStorage per session key. Set this to
  # browse or post as an alt account without logging the main one out. Whatever key you
  # use, log in under it — a session logged in under a different key does not count.
  session="$(cfg_get session)"
  [ -n "$session" ] && args+=("--terminal-browser-session=$session")

  if [ "$placement" = "split" ]; then
    # Preferred: let herdr spawn the pane, which keeps the launch command out of a
    # shell and so out of the pane. Falls through to terminal-browser's own splitter
    # when herdr cannot do it.
    if herdr_pane_open "$url" "${split:-right}"; then
      exit 0
    fi

    # terminal-browser's split path also ends by printing the new browser's instance
    # record as JSON to stdout. Its errors go to stderr through a separate path, so
    # dropping stdout loses nothing.
    #
    # This redirect is ONLY safe for a split. On the "here" path stdout is the kitty
    # graphics channel the browser renders through, and silencing it renders nothing.
    exec "$tb" "${args[@]}" >/dev/null
  fi

  exec "$tb" "${args[@]}"
}

# copy_to_clipboard — put stdin on the system clipboard. Best effort: returns non-zero
# when the platform has no clipboard tool, and the caller carries on regardless.
#
# The draft is copied on every post so that nothing you wrote is ever trapped in a pane
# that has already closed — if the composer does not pre-fill for any reason, the text is
# one paste away.
copy_to_clipboard() {
  if command -v pbcopy >/dev/null 2>&1; then
    pbcopy
  elif [ -n "${WAYLAND_DISPLAY:-}" ] && command -v wl-copy >/dev/null 2>&1; then
    wl-copy
  elif command -v xclip >/dev/null 2>&1; then
    xclip -selection clipboard
  elif command -v xsel >/dev/null 2>&1; then
    xsel --clipboard --input
  else
    cat >/dev/null
    return 1
  fi
}

# True when terminal-browser already has a browser running in this herdr tab.
#
# `ls` without --all is already scoped to the current tab, so a non-empty list is the
# answer. Checked with grep rather than jq because this runs on the posting path, where
# jq is optional.
browser_in_current_tab() {
  local tb out
  tb="$(resolve_terminal_browser)"
  [ -n "$tb" ] || return 1
  out=$("$tb" ls --json 2>/dev/null) || return 1
  printf '%s' "$out" | grep -q '"key"'
}

# tb_send_or_open <url> — show a URL without necessarily opening a pane.
#
# If you are already looking at x.com in this tab, the composer opens as a new tab inside
# that browser: no second pane, no layout change. Otherwise this falls back to opening a
# browser the usual way.
tb_send_or_open() {
  local url="$1" tb

  tb="$(require_terminal_browser)" || exit $?

  if browser_in_current_tab; then
    # new-tab prints the browser record on success; its errors go to stderr.
    exec "$tb" new-tab "$url" >/dev/null
  fi

  tb_open "$url" split
}

# Print the directory a plugin pane should open in, or nothing (in which case the
# caller omits --cwd and lets herdr choose).
#
# `herdr plugin pane open` defaults a pane's cwd to the PLUGIN ROOT, not the workspace
# (herdr 0.8.0), which would drop the editor into this plugin's source tree. herdr
# passes the invocation context as JSON in HERDR_PLUGIN_CONTEXT_JSON; we prefer the cwd
# of the pane the user was in when they hit the key over the workspace's. Extracted with
# sed to avoid requiring jq for a filesystem path.
plugin_target_cwd() {
  local ctx="${HERDR_PLUGIN_CONTEXT_JSON:-}"
  [ -n "$ctx" ] || return 0

  local key val
  for key in focused_pane_cwd workspace_cwd; do
    val=$(printf '%s' "$ctx" | sed -n "s/.*\"$key\":\"\([^\"]*\)\".*/\1/p")
    if [ -n "$val" ] && [ -d "$val" ]; then
      printf '%s' "$val"
      return 0
    fi
  done
}
