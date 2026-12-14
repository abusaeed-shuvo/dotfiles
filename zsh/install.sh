#!/usr/bin/env bash
# install.sh — installs everything the fish-like zsh setup needs.
# Safe to re-run: already-present tools/plugins are skipped (idempotent).
# Usage:  ./install.sh            (install binaries + plugins + link configs)
#         ./install.sh --check    (only report what's missing; installs nothing)
#
# Package managers: apt (Debian/Ubuntu/Mint), dnf (Fedora/RHEL), pacman (Arch).
# NOTE: fzf and lazygit are Go tools — installed from the distro package or a
# GitHub release, never `cargo install` (incorrect fallback removed).
# Rust tools (atuin, zoxide) keep a cargo fallback.

set -u

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname -- "$SCRIPT_DIR")"
ZSH_DIR="$REPO_ROOT/zsh"
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_CUSTOM="${ZSH}/custom"
PLUGINS_DIR="$ZSH_CUSTOM/plugins"

have() { command -v "$1" >/dev/null 2>&1; }
note() { printf '\n== %s ==\n' "$*"; }
skip() { printf '  [skip] %s already present\n' "$*"; }
todo() { printf '  [missing] %s\n' "$*"; }
warn() { printf '  [warn] %s\n' "$*"; }
done_msg() { printf '  [done] %s\n' "$*"; }

# --- Package-manager abstraction ---------------------------------------------
pkg_install() {
    if have apt-get; then
        sudo apt-get update -qq && sudo apt-get install -y "$@"
    elif have dnf; then
        sudo dnf install -y "$@"
    elif have pacman; then
        sudo pacman -Sy --noconfirm --needed "$@"
    else
        return 1
    fi
}

pkg_name() {
    if have apt-get; then printf '%s' "$1";
    elif have dnf; then printf '%s' "$2";
    elif have pacman; then printf '%s' "$3";
    else printf '%s' "$1"; fi
}

# ensure_pkg <binary> <apt> <dnf> <pacman>
ensure_pkg() {
    local display="$1" apt_pkg="$2" dnf_pkg="$3" pac_pkg="$4"
    if have "$display"; then skip "$display"; return 0; fi
    todo "$display"
    [ "$CHECK_ONLY" = 1 ] && return 1
    local pkg; pkg="$(pkg_name "$apt_pkg" "$dnf_pkg" "$pac_pkg")"
    if pkg_install "$pkg" >/dev/null 2>&1; then
        done_msg "installed $display ($pkg)"
    else
        warn "could not install '$display' via distro package '$pkg'"
        return 1
    fi
}

# Best-effort GitHub release install (for Go tools absent from distro).
install_github_release() {
    local repo="$1" bin="$2"
    have curl || { warn "curl required for GitHub release install of $bin"; return 1; }
    local arch asset tmp found
    arch="$(uname -m)"
    case "$arch" in
        x86_64|amd64) arch="x86_64" ;;
        aarch64|arm64) arch="arm64" ;;
        *) warn "unsupported arch $arch"; return 1 ;;
    esac
    tmp="$(mktemp -d)" || return 1
    asset="$(curl -fsSL "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null | grep -oE "https://[^\"]*linux[^\"]*${arch}[^\"]*\.(tar\.gz|tgz|tar\.xz)" | head -n 1)"
    if [ -z "$asset" ]; then
        warn "no linux/${arch} asset for $repo — install $bin manually: https://github.com/$repo/releases"
        rm -rf "$tmp"; return 1
    fi
    mkdir -p "$HOME/.local/bin"
    if curl -fsSL "$asset" -o "$tmp/pkg.tar.gz" 2>/dev/null; then
        tar -xf "$tmp/pkg.tar.gz" -C "$tmp" 2>/dev/null
        found="$(find "$tmp" -maxdepth 2 -type f -name "$bin" | head -n 1)"
        if [ -n "$found" ]; then
            install -m 0755 "$found" "$HOME/.local/bin/$bin" && done_msg "installed $bin from $repo release"
        else
            warn "binary '$bin' not found in $repo release archive"
        fi
    fi
    rm -rf "$tmp"
    have "$bin"
}

# --- 1. Binaries -------------------------------------------------------------
# fzf [Go], starship, eza, delta, btop, nvim, zoxide [Rust], direnv,
# atuin [Rust], lazygit [Go] (lg abbreviation target), fnm (own installer).
note "Binaries (distro packages)"
ensure_pkg fzf     fzf       fzf       fzf       || install_github_release junegunn/fzf fzf || true
ensure_pkg starship starship starship starship  || install_github_release starship/starship starship || true
ensure_pkg eza     eza       eza       eza       || true
ensure_pkg delta   git-delta git-delta git-delta || true
ensure_pkg btop    btop      btop      btop      || true
ensure_pkg nvim    neovim    neovim    neovim    || true
ensure_pkg zoxide  zoxide    zoxide    zoxide    || true
ensure_pkg direnv  direnv    direnv    direnv    || true
ensure_pkg atuin   atuin     atuin     atuin     || true
ensure_pkg lazygit lazygit   lazygit   lazygit   || install_github_release jesseduffield/lazygit lazygit || true

if ! have fnm; then
    todo "fnm"
    if [ "$CHECK_ONLY" = 0 ]; then
        if have curl; then
            curl -fsSL https://fnm.vercel.app/install | bash >/dev/null 2>&1 \
                && done_msg "installed fnm" || warn "fnm install failed — see https://github.com/Schniz/fnm"
        else
            warn "curl required to install fnm"
        fi
    fi
else
    skip "fnm"
fi

# Cargo fallback: Rust tools only (NOT fzf/lazygit — those are Go).
if [ "$CHECK_ONLY" = 0 ] && have cargo; then
    have zoxide || cargo install zoxide >/dev/null 2>&1 || warn "cargo install zoxide failed"
    have atuin  || cargo install atuin  >/dev/null 2>&1 || warn "cargo install atuin failed"
fi

# --- 2. oh-my-zsh --------------------------------------------------------------
note "oh-my-zsh"
if [ -d "$ZSH" ]; then
    skip "oh-my-zsh ($ZSH)"
elif [ "$CHECK_ONLY" = 1 ]; then
    todo "oh-my-zsh -> $ZSH"
else
    if have curl; then
        RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" >/dev/null 2>&1 \
            && done_msg "installed oh-my-zsh" || warn "oh-my-zsh install failed"
    else
        warn "curl required to install oh-my-zsh"
    fi
fi

# --- 3. Custom plugins (clone into $ZSH_CUSTOM/plugins) ------------------------
note "Custom plugins ($PLUGINS_DIR)"
clone_plugin() {
    local name="$1" url="$2" recurse="${3:-}"
    local dest="$PLUGINS_DIR/$name"
    if [ -d "$dest" ]; then skip "$name ($dest)"; return 0; fi
    todo "$name plugin -> $dest"
    [ "$CHECK_ONLY" = 1 ] && return 1
    mkdir -p "$PLUGINS_DIR"
    # --recurse-submodules REQUIRED for zsh-abbr (zsh-job-queue submodule).
    if [ "$recurse" = "recurse" ]; then
        git clone --depth 1 --recurse-submodules --shallow-submodules "$url" "$dest" && done_msg "cloned $name (with submodules)"
    else
        git clone --depth 1 "$url" "$dest" && done_msg "cloned $name"
    fi
}
clone_plugin zsh-abbr                https://github.com/olets/zsh-abbr              recurse
clone_plugin fzf-tab                 https://github.com/Aloxaf/fzf-tab
clone_plugin zsh-autosuggestions     https://github.com/zsh-users/zsh-autosuggestions
clone_plugin zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting
clone_plugin zsh-completions         https://github.com/zsh-users/zsh-completions

# --- 4. Config links (plain symlinks; never clobber regular files) -------------
note "Config links"
link_if_missing() {
    local src="$1" dest="$2"
    if [ -L "$dest" ] && [ "$(readlink -f "$dest")" = "$(readlink -f "$src")" ]; then
        skip "$dest (already linked)"; return 0
    fi
    if [ -e "$dest" ] && [ ! -L "$dest" ]; then
        printf '  [keep] %s exists and is not a symlink — left untouched\n' "$dest"
        return 0
    fi
    todo "$dest -> $src"
    [ "$CHECK_ONLY" = 1 ] && return 1
    mkdir -p "$(dirname -- "$dest")"
    ln -sfn "$src" "$dest" && done_msg "linked $dest"
}
link_if_missing "$ZSH_DIR/.zshrc" "$HOME/.zshrc"
link_if_missing "$ZSH_DIR/.zshenv" "$HOME/.zshenv"
link_if_missing "$ZSH_DIR/.zprofile" "$HOME/.zprofile"
link_if_missing "$REPO_ROOT/starship/starship.toml" "${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml"
link_if_missing "$ZSH_DIR/zsh-abbr/user-abbreviations" "${XDG_CONFIG_HOME:-$HOME/.config}/zsh-abbr/user-abbreviations"

# --- 5. Summary -----------------------------------------------------------------
note "Summary"
missing=0
for tool in fzf starship eza fnm delta btop nvim zoxide direnv atuin lazygit; do
    have "$tool" || { echo "  still missing: $tool"; missing=1; }
done
[ -d "$ZSH" ] || { echo "  still missing: oh-my-zsh"; missing=1; }
for plugin in zsh-abbr fzf-tab zsh-autosuggestions zsh-syntax-highlighting zsh-completions; do
    [ -d "$PLUGINS_DIR/$plugin" ] || { echo "  still missing: $plugin plugin"; missing=1; }
done

if [ "$missing" = 0 ]; then
    echo "All set. Open a new zsh session (or run: exec zsh) to pick everything up."
else
    echo "Some pieces are still missing — re-run after installing them above."
fi
