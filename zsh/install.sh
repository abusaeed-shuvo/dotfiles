#!/usr/bin/env bash
# install.sh — installs everything the fish-like zsh setup needs.
# Safe to re-run: already-present tools/plugins are skipped.
# Usage:  ./install.sh            (install binaries + zsh-abbr plugin)
#         ./install.sh --check    (only report what's missing)

set -u

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

have() { command -v "$1" >/dev/null 2>&1; }

note() { printf '\n== %s ==\n' "$*"; }
skip() { printf '  [skip] %s already present\n' "$*"; }
todo() { printf '  [missing] %s\n' "$*"; }

# --- 1. Binaries -------------------------------------------------------------
# fzf        -> Ctrl-R / Ctrl-T widgets (oh-my-zsh fzf plugin)
# zoxide     -> fish-style `cd <partial>` jumping
# direnv     -> per-directory env (same as your fish config)
# atuin      -> fuzzy Ctrl-R history search (sqlite-backed)
# lazygit    -> target of the `lg` abbreviation

note "Binaries"
for tool in fzf zoxide direnv atuin lazygit; do
    if have "$tool"; then
        skip "$tool"
    else
        todo "$tool"
        [ "$CHECK_ONLY" = 1 ] && continue
        if have apt-get; then
            sudo apt-get install -y "$tool" 2>/dev/null \
                || echo "  [warn] apt has no '$tool' (see fallback below)"
        fi
    fi
done

# Cargo fallback for anything apt doesn't carry (atuin/zoxide/lazygit/fzf are all Rust)
if [ "$CHECK_ONLY" = 0 ] && have cargo; then
    for tool in fzf zoxide atuin; do
        have "$tool" || { echo "  [cargo] installing $tool"; cargo install "$tool"; }
    done
    have lazygit || { echo "  [cargo] installing lazygit"; cargo install lazygit; }
    have direnv  || echo "  [warn] direnv: install via apt (package 'direnv') or https://direnv.net"
fi

# --- 2. zsh-abbr plugin (fish-style abbreviations) ---------------------------
note "zsh-abbr plugin"
ABBR_DIR="$HOME/.oh-my-zsh/custom/plugins/zsh-abbr"
if [ -d "$ABBR_DIR" ]; then
    skip "zsh-abbr ($ABBR_DIR)"
elif [ "$CHECK_ONLY" = 1 ]; then
    todo "zsh-abbr plugin -> $ABBR_DIR"
else
    # --recurse-submodules is REQUIRED: zsh-abbr depends on the zsh-job-queue
    # submodule; without it the plugin retries (and fails) on every shell launch.
    git clone --depth 1 --recurse-submodules --shallow-submodules \
        https://github.com/olets/zsh-abbr "$ABBR_DIR" \
        && echo "  [done] cloned zsh-abbr (with submodules)"
fi

# --- 3. fzf-tab / autosuggestions / highlighting presence check ------------
note "Existing plugin clones in ~/.zsh (referenced by .zshrc fpath)"
for plugin in fzf-tab zsh-autosuggestions zsh-syntax-highlighting zsh-completions; do
    if [ -d "$HOME/.zsh/$plugin" ]; then
        skip "$plugin"
    else
        todo "$plugin (optional; oh-my-zsh custom copies also work)"
    fi
done

# --- 4. Summary ---------------------------------------------------------------
note "Summary"
missing=0
for tool in fzf zoxide direnv atuin lazygit; do
    have "$tool" || { echo "  still missing: $tool"; missing=1; }
done
[ -d "$ABBR_DIR" ] || { echo "  still missing: zsh-abbr plugin"; missing=1; }

if [ "$missing" = 0 ]; then
    echo "All set. Open a new zsh session (or run: exec zsh) to pick everything up."
else
    echo "Some pieces are still missing — re-run after installing them above."
fi
