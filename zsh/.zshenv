# Debian/Ubuntu /etc/zsh/zshrc runs compinit globally; OMZ runs it too.
# Set this in .zshenv (sourced before /etc/zsh/zshrc) to skip the global one.
skip_global_compinit=1

typeset -U path

# Central shared environment: PATH, EDITOR/VISUAL, PNPM_HOME, BUN_INSTALL,
# Android SDK, Cargo/Deno/Nix env files, and ~/.config/shell/env.local.sh.
# POSIX; safe for every zsh invocation (login, interactive, scripts).
# fnm stays in .zshrc: it needs a fresh per-shell FNM_MULTISHELL_PATH.
[ -f "$HOME/.config/shell/env.sh" ] && . "$HOME/.config/shell/env.sh"

# ---------- Local overrides (machine-specific; not committed) ----------
# Written by the repo-root ./install.sh when a tool dir is missing/custom:
# e.g. export ANDROID_HOME=..., export NDK_HOME="$ANDROID_HOME/ndk/<version>".
[ -f "$HOME/.zshenv.local" ] && source "$HOME/.zshenv.local"
