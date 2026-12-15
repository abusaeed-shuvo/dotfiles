#!/usr/bin/env bash
# install.sh — installs everything the fish-like zsh setup needs.
# Safe to re-run: already-present tools/plugins are skipped (idempotent).
# Usage:  ./install.sh            (install binaries + plugins + link configs)
#         ./install.sh --check    (only report what's missing; installs nothing)
#
# Package managers: apt (Debian/Ubuntu/Mint) is the primary, tested target.
# dnf (Fedora/RHEL) and pacman (Arch) branches are kept but UNTESTED on
# this machine (Linux Mint 27 / Ubuntu-based, x86_64, 8 GB RAM).
# Order of preference on low-RAM machines: distro package, then prebuilt
# GitHub release binary, then (explicit last resort, with warning)
# `CARGO_BUILD_JOBS=2 cargo install`. Go tools (fzf, lazygit) never use cargo.
# Rust tools (atuin, zoxide) use cargo only as that last resort.
# Optional env: APT_OPTS — extra apt-get options, e.g.
#   APT_OPTS='-o Acquire::ForceIPv4=true' ./install.sh
# (not hardcoded; useful on IPv4-only networks).

set -u

CHECK_ONLY=0
[ "${1:-}" = "--check" ] && CHECK_ONLY=1

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname -- "$SCRIPT_DIR")"
ZSH_DIR="$REPO_ROOT/zsh"
export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
ZSH_CUSTOM="${ZSH}/custom"
PLUGINS_DIR="$ZSH_CUSTOM/plugins"

# Architecture pattern for GitHub release asset names (fzf: linux_amd64,
# starship: x86_64-unknown-linux-gnu, lazygit: linux_x86_64).
case "$(uname -m)" in
    x86_64|amd64)   ARCH_RE='(x86_64|amd64)' ;;
    aarch64|arm64)  ARCH_RE='(aarch64|arm64)' ;;
    *)              ARCH_RE='(x86_64|amd64)' ;;
esac

have() { command -v "$1" >/dev/null 2>&1; }
note() { printf '\n== %s ==\n' "$*"; }
skip() { printf '  [skip] %s already present\n' "$*"; }
todo() { printf '  [missing] %s\n' "$*"; }
warn() { printf '  [warn] %s\n' "$*"; }
done_msg() { printf '  [done] %s\n' "$*"; }

# --- Package-manager abstraction ---------------------------------------------
# apt: `apt-get update` runs ONCE (apt_update_once), never chained with && —
# a failure for an unrelated third-party repo (e.g. Steam, IPv6) must not
# skip installs. APT_OPTS is word-split intentionally (may hold several
# -o options).
APT_UPDATED=0
apt_update_once() {
    [ "$CHECK_ONLY" = 1 ] && return 0
    have apt-get || return 0
    [ "$APT_UPDATED" = 1 ] && return 0
    APT_UPDATED=1
    # shellcheck disable=SC2086
    if ! sudo apt-get $APT_OPTS update -qq; then
        warn "apt-get update failed (continuing; installs use existing lists) — retry manually or set APT_OPTS, e.g. APT_OPTS='-o Acquire::ForceIPv4=true'"
    fi
}
pkg_install() {
    if have apt-get; then
        apt_update_once
        # shellcheck disable=SC2086
        sudo apt-get $APT_OPTS install -y "$@"
    elif have dnf; then
        sudo dnf install -y "$@"
    elif have pacman; then
        # UNTESTED branch. No -y: `pacman -Sy pkg` is an unsupported
        # partial upgrade. -S --needed --noconfirm only.
        sudo pacman -S --needed --noconfirm "$@"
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

pick_asset() {   # stdin: GitHub release JSON; prints one tar.gz URL, preferring non-musl
    local urls
    urls="$(grep -ioE "https://[^\"]*/[^\"/]*(linux[^\"/]*${ARCH_RE}|${ARCH_RE}[^\"/]*linux)[^\"/]*\.(tar\.gz|tgz)")"
    printf '%s\n' "$urls" | grep -vi musl | head -n 1 | grep . || printf '%s\n' "$urls" | head -n 1
}

# Best-effort GitHub release install (for tools absent from distro).
install_github_release() {
    [ "$CHECK_ONLY" = 1 ] && return 1
    local repo="$1" bin="$2"
    have curl || { warn "curl required for GitHub release install of $bin"; return 1; }
    local asset tmp found http_code json
    tmp="$(mktemp -d)" || return 1
    json="$(mktemp)"
    # Capture HTTP status so 403/rate-limit is loud, not a silent empty asset.
    http_code="$(curl -sSL -A "dotfiles-install" -o "$json" -w '%{http_code}' "https://api.github.com/repos/${repo}/releases/latest" 2>/dev/null || printf '000')"
    if [ "$http_code" = "403" ] || [ "$http_code" = "429" ]; then
        warn "GitHub API HTTP $http_code (rate limit?) fetching $repo releases — install $bin manually: https://github.com/$repo/releases"
        rm -rf "$tmp" "$json"; return 1
    fi
    if [ "$http_code" != "200" ]; then
        warn "GitHub API HTTP $http_code fetching $repo releases — install $bin manually: https://github.com/$repo/releases"
        rm -rf "$tmp" "$json"; return 1
    fi
    asset="$(pick_asset < "$json")"
    # Guard: some repos ship sibling binaries (atuin-server-*, ...) that can
    # sort first. The wanted basename is $bin followed by a version digit or
    # the arch token (atuin-x86_64-..., fzf-0.76.0-..., lazygit_0.68.0_...),
    # not $bin-<word>-... Re-pick with that stricter pattern if needed.
    if ! printf '%s' "$asset" | grep -qE "/${bin}[-_]([0-9]|${ARCH_RE})"; then
        asset="$(grep -ioE "https://[^\"]*/${bin}[-_]([0-9]|${ARCH_RE})[^\"/]*\.(tar\.gz|tgz)" "$json" | grep -vi musl | head -n 1)"
        [ -n "$asset" ] || asset="$(grep -ioE "https://[^\"]*/${bin}[-_]([0-9]|${ARCH_RE})[^\"/]*\.(tar\.gz|tgz)" "$json" | head -n 1)"
    fi
    rm -f "$json"
    if [ -z "$asset" ]; then
        warn "no linux asset (${ARCH_RE}) for $repo — install $bin manually: https://github.com/$repo/releases"
        rm -rf "$tmp"; return 1
    fi
    mkdir -p "$HOME/.local/bin"
    if [ -n "$asset" ] && curl -fsSL "$asset" -o "$tmp/pkg.tar.gz" 2>/dev/null; then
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

# --- 1. Prerequisites --------------------------------------------------------
# zsh/git/curl first: the oh-my-zsh installer needs zsh, plugin clones need
# git, and GitHub-release/fnm installs need curl.
note "Prerequisites"
ensure_pkg zsh  zsh  zsh  zsh  || true
ensure_pkg git  git  git  git  || true
ensure_pkg curl curl curl curl || true

# --- 2. Binaries -------------------------------------------------------------
# fzf [Go], starship, eza, delta, btop, nvim, zoxide [Rust], direnv,
# atuin [Rust], lazygit [Go] (lg abbreviation target), fnm (own installer).
# Order: distro package, then GitHub release binary, then cargo (Rust only,
# explicit last resort — see cargo_fallback below).
note "Binaries (distro packages)"
ensure_pkg fzf     fzf       fzf       fzf       || install_github_release junegunn/fzf fzf || true
ensure_pkg starship starship starship starship  || install_github_release starship/starship starship || true
ensure_pkg eza     eza       eza       eza       || true
ensure_pkg delta   git-delta git-delta git-delta || true
ensure_pkg btop    btop      btop      btop      || true
ensure_pkg nvim    neovim    neovim    neovim    || true
# zoxide: its x86_64 release asset is musl-only
# (zoxide-<v>-x86_64-unknown-linux-musl.tar.gz, verified against
# ajeetdsouza/zoxide v0.11.0) — pick_asset prefers non-musl but falls back.
ensure_pkg zoxide  zoxide    zoxide    zoxide    || install_github_release ajeetdsouza/zoxide zoxide || true
ensure_pkg direnv  direnv    direnv    direnv    || true
ensure_pkg atuin   atuin     atuin     atuin     || install_github_release atuinsh/atuin atuin || true
ensure_pkg lazygit lazygit   lazygit   lazygit   || install_github_release jesseduffield/lazygit lazygit || true

# Debian naming: package `bat` installs `batcat`, `fd-find` installs `fdfind`.
# Symlinks (not aliases) so scripts, fzf and fzf-tab previews find `bat`/`fd`.
# Only link when the Debian binary exists; never install bat/fd-find for this.
if have apt-get && [ "$CHECK_ONLY" = 0 ]; then
    mkdir -p "$HOME/.local/bin" 2>/dev/null
    if have batcat && ! have bat; then
        ln -sfn "$(command -v batcat)" "$HOME/.local/bin/bat" && done_msg "linked bat -> batcat (Debian naming)"
    fi
    if have fdfind && ! have fd; then
        ln -sfn "$(command -v fdfind)" "$HOME/.local/bin/fd" && done_msg "linked fd -> fdfind (Debian naming)"
    fi
fi

if ! have fnm; then
    todo "fnm"
    if [ "$CHECK_ONLY" = 0 ]; then
        if have curl; then
            # --skip-shell: without it fnm appends to ~/.zshrc (may be a
            # symlink into this repo — never let an installer edit it).
            curl -fsSL https://fnm.vercel.app/install | bash -s -- --skip-shell >/dev/null 2>&1 \
                && done_msg "installed fnm" || warn "fnm install failed — see https://github.com/Schniz/fnm"
        else
            warn "curl required to install fnm"
        fi
    fi
else
    skip "fnm"
fi

# Cargo fallback: Rust tools only (NOT fzf/lazygit — those are Go).
# Explicit last resort: compiling on an 8 GB, ~90%-RAM-used machine risks
# OOM/swap thrash, hence CARGO_BUILD_JOBS=2 and a printed warning.
cargo_fallback() {
    have "$1" && return 0
    [ "$CHECK_ONLY" = 1 ] && return 0
    have cargo || { warn "cargo not found; cannot build $1 from source — install a distro package or release binary instead"; return 1; }
    warn "LAST RESORT: building $1 with cargo (CARGO_BUILD_JOBS=2) — compilation can use significant RAM on this 8 GB machine; prefer distro/release installs"
    if CARGO_BUILD_JOBS=2 cargo install "$1" >/dev/null 2>&1; then
        done_msg "built $1 via cargo (last resort)"
    else
        warn "cargo install $1 failed"
        return 1
    fi
}
cargo_fallback zoxide || true
cargo_fallback atuin || true

# --- 3. oh-my-zsh --------------------------------------------------------------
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

# --- 4. Custom plugins (clone into $ZSH_CUSTOM/plugins) ------------------------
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

# --- 5. Config links (plain symlinks; never clobber regular files) -------------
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

# --- 6. Summary -----------------------------------------------------------------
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
