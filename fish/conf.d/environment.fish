# ~/.config/fish/conf.d/environment.fish
# Fish mirror of ~/.config/shell/env.sh (POSIX). Fish cannot source POSIX
# syntax, so the same defaults/PATH entries are declared here natively.
# PARITY: keep in sync with shell/env.sh - a test compares the exported
# vars + PATH set from both and fails on drift. Prefer extending BOTH files.
# Private values live in ~/.config/shell/env.local.fish (chmod 600), sourced last.
# fnm is deliberately NOT here: conf.d/fnm.fish owns the per-shell
# FNM_MULTISHELL_PATH hook.

# --- Editor (only if unset, so caller choice wins) ----------------------------
if not set -q EDITOR; or test -z "$EDITOR"
    if command -q nvim
        set -gx EDITOR nvim
    else
        set -gx EDITOR vim
    end
end
if not set -q VISUAL; or test -z "$VISUAL"
    set -gx VISUAL $EDITOR
end

# --- Tool roots (defaults only; override in env.local.fish) -------------------
set -q PNPM_HOME; or set -gx PNPM_HOME $HOME/.local/share/pnpm
set -q BUN_INSTALL; or set -gx BUN_INSTALL $HOME/.bun
set -q ANDROID_HOME; or set -gx ANDROID_HOME $HOME/Android/Sdk
set -q ANDROID_SDK_ROOT; or set -gx ANDROID_SDK_ROOT $ANDROID_HOME
set -q KILO_HOME; or set -gx KILO_HOME $HOME/.kilo
set -q OPENCODE_BIN; or set -gx OPENCODE_BIN $HOME/.opencode/bin
set -q LUA_LANGUAGE_SERVER_BIN; or set -gx LUA_LANGUAGE_SERVER_BIN $HOME/tools/lua-language-server/bin

# --- PATH (fish_add_path is idempotent and skips duplicates/non-dirs) ---------
fish_add_path $HOME/.local/bin
fish_add_path $HOME/bin
fish_add_path $HOME/.config/composer/vendor/bin
fish_add_path $HOME/opt/cross/bin
fish_add_path $PNPM_HOME/bin
fish_add_path $BUN_INSTALL/bin
fish_add_path $LUA_LANGUAGE_SERVER_BIN
fish_add_path $KILO_HOME/bin
fish_add_path $OPENCODE_BIN
fish_add_path $ANDROID_HOME/platform-tools
fish_add_path $ANDROID_HOME/cmdline-tools/latest/bin
fish_add_path /usr/lib/android-sdk/cmdline-tools/22.0/bin

# --- Private / machine-specific overrides (optional, never committed) ----------
if test -f $HOME/.config/shell/env.local.fish
    source $HOME/.config/shell/env.local.fish
end
