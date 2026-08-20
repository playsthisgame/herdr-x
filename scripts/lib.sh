# Shared helpers for herdr-x. Sourced, not executed.
#
# Used by both bin/xpost (which a user can run straight from a shell) and the herdr
# action launchers, so nothing in here may assume it is running under herdr.

# Directory holding this plugin's user config. herdr exports HERDR_PLUGIN_CONFIG_DIR
# into plugin processes; outside herdr we fall back to the path herdr would have used,
# so `xpost` from a plain shell reads the same settings as the pane.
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

# Print the editor command to open the draft in, as a shell word list ("code -w" and
# friends are valid). Order: explicit config, $VISUAL, $EDITOR, then whatever is
# actually installed. A pane started by the herdr server often has neither VISUAL nor
# EDITOR set, which is why the config key and the final search exist.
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

# Print the directory the composer pane should open in, or nothing (in which case the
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
