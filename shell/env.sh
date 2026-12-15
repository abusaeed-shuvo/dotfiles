# ~/.config/shell/env.sh — single source of truth for shared environment.
# POSIX sh syntax: source it (`. env.sh`), never execute it. Safe to source
# repeatedly and from bash/zsh/sh/dash. Fish uses conf.d/environment.fish
# (mirror of this file; parity is tested, not parsed at startup).
#
# Order: defaults (${VAR:-...} so caller/parent wins) -> deduped PATH ->
# optional tool env files -> env.local.sh (private, if present).
# fnm is deliberately NOT here: `fnm env` must create a per-shell
# FNM_MULTISHELL_PATH; each shell owns that hook (see .zshrc/.bashrc).

# Double-source guard: login + interactive starters may both reach us.
if [ -n "${_SHELL_ENV_LOADED:-}" ]; then
    return 0 2>/dev/null || exit 0
fi
_SHELL_ENV_LOADED=1
export _SHELL_ENV_LOADED

# --- Editor -------------------------------------------------------------------
# Only set if unset, so a deliberate caller choice always wins. Prefer nvim.
if [ -z "${EDITOR:-}" ]; then
    if command -v nvim >/dev/null 2>&1; then
        EDITOR=nvim
    else
        EDITOR=vim
    fi
    export EDITOR
fi
if [ -z "${VISUAL:-}" ]; then
    VISUAL="$EDITOR"
    export VISUAL
fi

# --- Tool roots (defaults; override in env.local.sh or caller env) ------------
export PNPM_HOME="${PNPM_HOME:-$HOME/.local/share/pnpm}"
export BUN_INSTALL="${BUN_INSTALL:-$HOME/.bun}"
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Android/Sdk}"
# SDK root, NOT platform-tools (fixed from the old .zshenv value).
export ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$ANDROID_HOME}"
export KILO_HOME="${KILO_HOME:-$HOME/.kilo}"
export OPENCODE_BIN="${OPENCODE_BIN:-$HOME/.opencode/bin}"
export LUA_LANGUAGE_SERVER_BIN="${LUA_LANGUAGE_SERVER_BIN:-$HOME/tools/lua-language-server/bin}"

# --- PATH: prepend only existing dirs, never duplicate ------------------------
# Append-only helper: keeps first occurrence (highest priority already there).
# Note: entries keep the order below relative to each other only when newly
# added; existing entries are left exactly where the caller put them.
_shell_env_prepend_path() {
    case ":${PATH:-}:" in
        *":$1:"*) ;;
        *) [ -d "$1" ] && PATH="$1${PATH:+:$PATH}" ;;
    esac
}
_shell_env_prepend_path "$HOME/.local/bin"
_shell_env_prepend_path "$HOME/bin"
_shell_env_prepend_path "$HOME/.config/composer/vendor/bin"
_shell_env_prepend_path "$HOME/opt/cross/bin"
_shell_env_prepend_path "$PNPM_HOME/bin"
_shell_env_prepend_path "$BUN_INSTALL/bin"
_shell_env_prepend_path "$LUA_LANGUAGE_SERVER_BIN"
_shell_env_prepend_path "$KILO_HOME/bin"
_shell_env_prepend_path "$OPENCODE_BIN"
_shell_env_prepend_path "$ANDROID_HOME/platform-tools"
_shell_env_prepend_path "$ANDROID_HOME/cmdline-tools/latest/bin"
_shell_env_prepend_path "/usr/lib/android-sdk/cmdline-tools/22.0/bin"
unset -f _shell_env_prepend_path
export PATH

# --- Tool-managed env files (each guards its own PATH dedup) ------------------
# Cargo/rustup, Deno, Nix: sourced here once instead of from 3 startup files.
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
[ -f "${DENO_ENV:-$HOME/.deno/env}" ] && . "${DENO_ENV:-$HOME/.deno/env}"
if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then
    . "$HOME/.nix-profile/etc/profile.d/nix.sh"
fi

# --- Private / machine-specific overrides (optional, never committed) ----------
if [ -f "$HOME/.config/shell/env.local.sh" ]; then
    . "$HOME/.config/shell/env.local.sh"
fi
