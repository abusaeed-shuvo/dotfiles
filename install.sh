#!/usr/bin/env bash
# install.sh — portable, interactive dotfiles installer for the whole repo.
#
#   ./install.sh            interactive: confirm user/home, back up existing
#                           configs, link zsh/fish/starship configs, probe
#                           optional tool dirs, offer tool installation
#   ./install.sh --check    dry run: report only; installs/links/writes nothing
#   ./install.sh --yes      non-interactive: detected user/home, back up +
#                           link automatically, skip missing-dir prompts,
#                           skip tool installation (safe for scripts/CI)
#   ./install.sh --tools    non-interactive like --yes, but also delegate
#                           missing tools/plugins to zsh/install.sh
#   ./install.sh --no-tools never delegate tool installation
#
# Portability rules:
#   * Nothing here hardcodes a username. The target user/home are detected
#     ($USER/$HOME, or $SUDO_USER under sudo) and confirmed interactively.
#   * Tracked configs use $HOME and guard every optional source/PATH entry,
#     so they work for anyone as-is.
#   * Machine-specific choices (custom/missing-but-wanted tool dirs) are
#     written to GENERATED, gitignored local files — never to tracked files:
#       ~/.zshenv.local                                  (sourced by .zshenv)
#       ~/.config/fish/conf.d/99-dotfiles-local.fish     (fish local override)
#   * Existing files are never overwritten in place: they are moved to
#     ~/.dotfiles-backup/<timestamp>/ (with a manifest.txt) before linking.
#     Re-running is idempotent: correct symlinks are skipped.
#
# Optional env: APT_OPTS is passed through to zsh/install.sh (see README).

set -u

CHECK_ONLY=0 ASSUME_YES=0 WANT_TOOLS=""   # WANT_TOOLS: ""=ask, yes, no
for arg in "$@"; do
    case "$arg" in
        --check) CHECK_ONLY=1 ;;
        --yes|-y) ASSUME_YES=1 ;;
        --tools) ASSUME_YES=1; WANT_TOOLS=yes ;;
        --no-tools) WANT_TOOLS=no ;;
        -h|--help) sed -n '2,30p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
    esac
done
[ "$CHECK_ONLY" = 1 ] && ASSUME_YES=0
INTERACTIVE=0
[ -t 0 ] && [ "$ASSUME_YES" = 0 ] && INTERACTIVE=1

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
[ -f "$REPO_ROOT/zsh/.zshrc" ] || { echo "install.sh must live in the dotfiles repo root" >&2; exit 1; }

note()  { printf '\n== %s ==\n' "$*"; }
skip_() { printf '  [skip] %s\n' "$*"; }
todo()  { printf '  [missing] %s\n' "$*"; }
warn()  { printf '  [warn] %s\n' "$*"; }
done_() { printf '  [done] %s\n' "$*"; }
have()  { command -v "$1" >/dev/null 2>&1; }

# ask_yes_no <question> <default y|n> -> return 0 for yes
ask_yes_no() {
    local q="$1" def="$2" ans=""
    [ "$INTERACTIVE" = 1 ] || { [ "$def" = y ]; return; }
    if [ "$def" = y ]; then printf '  %s [Y/n] ' "$q"; else printf '  %s [y/N] ' "$q"; fi
    read -r ans || ans=""
    case "$ans" in
        y|Y|yes|YES) return 0 ;;
        n|N|no|NO) return 1 ;;
        *) [ "$def" = y ] ;;
    esac
}

# expand_leading_tilde <path> : ~/x -> $TARGET_HOME/x (no eval)
expand_tilde() {
    case "$1" in
        "~") printf '%s' "$TARGET_HOME" ;;
        "~/"*) printf '%s/%s' "$TARGET_HOME" "${1#'~/'}" ;;
        *) printf '%s' "$1" ;;
    esac
}

# --- 1. Target user / home -----------------------------------------------------
# Under sudo, $HOME/$USER point at root: prefer $SUDO_USER's home.
TARGET_USER="${USER:-$(id -un)}"
TARGET_HOME="$HOME"
if [ "${EUID:-$(id -u)}" = 0 ] && [ -n "${SUDO_USER:-}" ]; then
    TARGET_USER="$SUDO_USER"
    TARGET_HOME="$(getent passwd "$SUDO_USER" 2>/dev/null | cut -d: -f6)"
    [ -n "$TARGET_HOME" ] || TARGET_HOME="/home/$SUDO_USER"
    warn "running as root via sudo — targeting $SUDO_USER ($TARGET_HOME); links will be owned by root, re-run without sudo or chown afterwards"
fi
: "${TARGET_HOME:=/home/$TARGET_USER}"
case "$TARGET_HOME" in /*) ;; *) TARGET_HOME="/home/$TARGET_USER" ;; esac

note "Target user & home"
printf '  user: %s\n  home: %s\n' "$TARGET_USER" "$TARGET_HOME"
if [ "$INTERACTIVE" = 1 ]; then
    if ask_yes_no "Use this user/home?" y; then :; else
        printf '  username [%s]: ' "$TARGET_USER"; read -r _u || _u=""
        [ -n "$_u" ] && TARGET_USER="$_u"
        printf '  home [%s]: ' "$TARGET_HOME"; read -r _h || _h=""
        [ -n "$_h" ] && TARGET_HOME="$(expand_tilde "$_h")"
    fi
fi
[ -d "$TARGET_HOME" ] || { echo "home directory $TARGET_HOME does not exist" >&2; exit 1; }
# Only allow writing into a home we plausibly own (avoid sudo cross-user mess).
if [ "${EUID:-$(id -u)}" != 0 ] && [ "$TARGET_HOME" != "$HOME" ]; then
    warn "target home ($TARGET_HOME) != \$HOME ($HOME); continuing, but file ownership may differ"
fi

XDG_CONFIG_HOME_T="${XDG_CONFIG_HOME:-$TARGET_HOME/.config}"
# When targeting another user, XDG vars in our env are meaningless: derive from home.
[ "$TARGET_HOME" != "$HOME" ] && XDG_CONFIG_HOME_T="$TARGET_HOME/.config"
XDG_DATA_HOME_T="$TARGET_HOME/.local/share"
[ "$TARGET_HOME" = "$HOME" ] && [ -n "${XDG_DATA_HOME:-}" ] && XDG_DATA_HOME_T="$XDG_DATA_HOME"

if have apt-get; then PM="apt"; elif have dnf; then PM="dnf"; elif have pacman; then PM="pacman"; else PM="none"; fi
printf '  config: %s\n  data:   %s\n  pkg mgr: %s\n' "$XDG_CONFIG_HOME_T" "$XDG_DATA_HOME_T" "$PM"

# --- 2. Backups + linking ------------------------------------------------------
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$TARGET_HOME/.dotfiles-backup/$STAMP"
MANIFEST="$BACKUP_DIR/manifest.txt"
BACKED_UP=0 LINKED=0 KEPT=0

backup_one() { # <dest>: move existing file/dir/symlink to backup, record manifest
    local dest="$1" rel="${1#"$TARGET_HOME"/}" bdest
    [ "$rel" = "$1" ] && rel="$(basename -- "$1")"
    bdest="$BACKUP_DIR/$rel"
    if [ "$CHECK_ONLY" = 1 ]; then
        printf '  [backup] %s -> %s (dry run)\n' "$dest" "$bdest"; BACKED_UP=$((BACKED_UP+1)); return 0
    fi
    mkdir -p "$(dirname -- "$bdest")" || return 1
    mv -- "$dest" "$bdest" || { warn "could not back up $dest"; return 1; }
    BACKED_UP=$((BACKED_UP+1))
    { printf '%s\t<-\t%s\n' "$bdest" "$dest"; } >> "$MANIFEST"
    done_ "backed up $dest -> $bdest"
}

link_file() { # <src> <dest>
    local src="$1" dest="$2"
    if [ -L "$dest" ] && [ "$(readlink -f "$dest" 2>/dev/null)" = "$(readlink -f "$src")" ]; then
        skip_ "$dest (already linked)"; return 0
    fi
    if [ -e "$dest" ] || [ -L "$dest" ]; then
        if [ -L "$dest" ]; then
            printf '  [warn] %s is a symlink to %s (not this repo)\n' "$dest" "$(readlink "$dest")"
        fi
        if [ "$CHECK_ONLY" = 1 ]; then
            printf '  [backup+link] %s -> %s (dry run)\n' "$dest" "$src"; BACKED_UP=$((BACKED_UP+1)); LINKED=$((LINKED+1)); return 0
        fi
        if [ "$INTERACTIVE" = 1 ] && ! ask_yes_no "Back up $dest and replace with a link to the repo file?" n; then
            printf '  [keep] %s left untouched\n' "$dest"; KEPT=$((KEPT+1)); return 0
        fi
        backup_one "$dest" || return 1
    fi
    if [ "$CHECK_ONLY" = 1 ]; then
        printf '  [link] %s -> %s (dry run)\n' "$dest" "$src"; LINKED=$((LINKED+1)); return 0
    fi
    mkdir -p "$(dirname -- "$dest")" || return 1
    ln -sfn "$src" "$dest" && { LINKED=$((LINKED+1)); done_ "linked $dest"; }
}

note "Backing up existing configs & linking ($([ "$CHECK_ONLY" = 1 ] && echo dry run || echo backup: $BACKUP_DIR))"
link_file "$REPO_ROOT/zsh/.zshrc"    "$TARGET_HOME/.zshrc"
link_file "$REPO_ROOT/zsh/.zshenv"   "$TARGET_HOME/.zshenv"
link_file "$REPO_ROOT/zsh/.zprofile" "$TARGET_HOME/.zprofile"
link_file "$REPO_ROOT/zsh/zsh-abbr/user-abbreviations" "$XDG_CONFIG_HOME_T/zsh-abbr/user-abbreviations"
link_file "$REPO_ROOT/starship/starship.toml" "$XDG_CONFIG_HOME_T/starship.toml"
link_file "$REPO_ROOT/bash/.profile" "$TARGET_HOME/.profile"
link_file "$REPO_ROOT/bash/.bashrc" "$TARGET_HOME/.bashrc"
link_file "$REPO_ROOT/bash/.bash_env" "$TARGET_HOME/.bash_env"
link_file "$REPO_ROOT/shell/env.sh" "$XDG_CONFIG_HOME_T/shell/env.sh"
# NOTE: ~/.config/shell/env.local.sh is private (chmod 600) and lives OUTSIDE
# this repo on purpose - never create/link a copy of it here.

# fish: link tracked files individually so fish's own state
# (fish_variables, completions, fisher plugins) never pollutes the repo.
have fish || todo "fish binary not found — linking fish configs anyway (install fish to use them)"
FISH_DIR="$REPO_ROOT/fish"; DOTFISH="$XDG_CONFIG_HOME_T/fish"
if [ -d "$FISH_DIR" ]; then
    while IFS= read -r -d '' f; do
        link_file "$f" "$DOTFISH/${f#"$FISH_DIR"/}"
    done < <(find "$FISH_DIR" -type f ! -name 'fish_variables' ! -name 'firecrawl.fish' -print0 | sort -z)
fi


# --- 3. Probe optional tools/dirs; optionally record overrides -----------------
note "Optional tool directories"
ZSH_LOCAL="$TARGET_HOME/.zshenv.local"
FISH_LOCAL="$DOTFISH/conf.d/99-dotfiles-local.fish"
ZSH_LOCAL_LINES="" FISH_LOCAL_LINES="" LOCAL_NOTES=""

probe_dir() {
    local key="$1" label="$2" def="$3" zsh_tmpl="$4" fish_line="$5" path="" ans=""
    if [ -n "${!key:-}" ]; then printf '  [ok] %s: already set (%s)\n' "$label" "${!key}"; return 0; fi
    if [ -d "$def" ]; then printf '  [ok] %s: %s\n' "$label" "$def"; return 0; fi
    todo "$label: $def not found"
    [ "$INTERACTIVE" = 1 ] || return 0
    printf '    Add %s to your shell env anyway? [y/N/custom path] ' "$def"
    read -r ans || ans=""
    case "$ans" in
        y|Y|yes) path="$def" ;;
        "") return 0 ;;
        *) path="$(expand_tilde "$ans")"; [ -d "$path" ] || warn "$path does not exist (yet) — recording anyway" ;;
    esac
    [ -n "$path" ] || return 0
    # shellcheck disable=SC2059
    ZSH_LOCAL_LINES="${ZSH_LOCAL_LINES}$(printf "$zsh_tmpl" "$path")
"
    if [ "$fish_line" != "--" ]; then
        # shellcheck disable=SC2059
        FISH_LOCAL_LINES="${FISH_LOCAL_LINES}$(printf "$fish_line" "$path")
"
    fi
    LOCAL_NOTES="${LOCAL_NOTES}  - $label: $path (not present at install time)
"
}

ANDROID_SDK=""
for c in "${ANDROID_HOME:-}" "${ANDROID_SDK_ROOT:-}" "$TARGET_HOME/Android/Sdk" "$TARGET_HOME/android-sdk" /usr/lib/android-sdk; do
    [ -n "$c" ] && [ -d "$c" ] && { ANDROID_SDK="$c"; break; }
done
if [ -n "$ANDROID_SDK" ]; then
    printf '  [ok] Android SDK: %s\n' "$ANDROID_SDK"
else
    todo "Android SDK: no SDK found (looked in ~/Android/Sdk, /usr/lib/android-sdk, \$ANDROID_HOME)"
    ANDROID_SDK="$TARGET_HOME/Android/Sdk"
    if [ "$INTERACTIVE" = 1 ]; then
        printf '    SDK path [%s] (Enter=accept, or type custom path): ' "$ANDROID_SDK"
        read -r _a || _a=""; [ -n "$_a" ] && ANDROID_SDK="$(expand_tilde "$_a")"
        if ask_yes_no "Record ANDROID_HOME=$ANDROID_SDK in ~/.zshenv.local even though not installed yet?" n; then
            ZSH_LOCAL_LINES="${ZSH_LOCAL_LINES}export ANDROID_HOME=\"$ANDROID_SDK\"
export ANDROID_SDK_ROOT=\"\$ANDROID_HOME/platform-tools\"
"
            FISH_LOCAL_LINES="${FISH_LOCAL_LINES}set -Ux ANDROID_HOME \"$ANDROID_SDK\"
set -Ux ANDROID_SDK_ROOT \$ANDROID_HOME
fish_add_path \$ANDROID_HOME/platform-tools
fish_add_path \$ANDROID_HOME/cmdline-tools/latest/bin
"
            LOCAL_NOTES="${LOCAL_NOTES}  - Android SDK (missing): $ANDROID_SDK
"
        fi
    fi
fi
if [ -d "$ANDROID_SDK/ndk" ]; then
    NDK_DIR="$(ls -d "$ANDROID_SDK"/ndk/*/ 2>/dev/null | sort -V | tail -n 1)"; NDK_DIR="${NDK_DIR%/}"
    if [ -n "$NDK_DIR" ]; then
        printf '  [ok] Android NDK: %s\n' "$NDK_DIR"
        ZSH_LOCAL_LINES="${ZSH_LOCAL_LINES}export NDK_HOME=\"$NDK_DIR\"
"
        LOCAL_NOTES="${LOCAL_NOTES}  - Android NDK: $NDK_DIR
"
    fi
fi

probe_dir LUA_LANGUAGE_SERVER_BIN "Lua language server bin" "$TARGET_HOME/tools/lua-language-server/bin" \
    'export LUA_LANGUAGE_SERVER_BIN="%s"; [[ -d $LUA_LANGUAGE_SERVER_BIN ]] && export PATH="$LUA_LANGUAGE_SERVER_BIN:$PATH"' 'fish_add_path "%s"'
probe_dir OPENCODE_BIN "OpenCode bin" "$TARGET_HOME/.opencode/bin" \
    'export OPENCODE_BIN="%s"; [[ -d $OPENCODE_BIN ]] && export PATH="$OPENCODE_BIN:$PATH"' 'fish_add_path "%s"'
probe_dir BUN_INSTALL "Bun" "$TARGET_HOME/.bun" \
    'export BUN_INSTALL="%s"; [[ -d $BUN_INSTALL/bin ]] && export PATH="$BUN_INSTALL/bin:$PATH"' 'fish_add_path "%s/bin"'
probe_dir PNPM_HOME "pnpm" "$XDG_DATA_HOME_T/pnpm" \
    'export PNPM_HOME="%s"; [[ -d $PNPM_HOME/bin ]] && export PATH="$PNPM_HOME/bin:$PATH"' 'fish_add_path "%s/bin"'
probe_dir KILO_HOME "Kilo" "$TARGET_HOME/.kilo" \
    'export KILO_HOME="%s"; [[ -d $KILO_HOME/bin ]] && export PATH="$KILO_HOME/bin:$PATH"' 'fish_add_path "%s/bin"'

for spec in \
    "deno:$TARGET_HOME/.deno/env:Deno" \
    "cargo:$TARGET_HOME/.cargo/env:Rustup/cargo" \
    "nix:$TARGET_HOME/.nix-profile/etc/profile.d/nix.sh:Nix" \
    "fnm:$XDG_DATA_HOME_T/fnm:fnm" \
    "composer:$TARGET_HOME/.config/composer/vendor/bin:Composer" \
    "cross:$TARGET_HOME/opt/cross/bin:cross toolchains" ; do
    _label="${spec%%:*}"; _rest="${spec#*:}"; _path="${_rest%:*}"; _label2="${_rest##*:}"
    if [ -e "$_path" ] || have "$_label"; then printf '  [ok] %s: %s\n' "$_label2" "$_path"
    else todo "$_label2: not found ($_path) — tracked config guards it, will be skipped"; fi
done
unset _label _rest _path _label2

if [ -n "$ZSH_LOCAL_LINES" ] && [ "$CHECK_ONLY" = 0 ]; then
    mkdir -p "$(dirname -- "$ZSH_LOCAL")"
    { printf '# Generated by dotfiles/install.sh for %s — machine/user specific, gitignored.\n' "$TARGET_USER"
      printf '%s' "$ZSH_LOCAL_LINES"; } > "$ZSH_LOCAL"
    done_ "wrote $ZSH_LOCAL"
elif [ -n "$ZSH_LOCAL_LINES" ]; then printf '  [dry-run] would write %s:\n%s' "$ZSH_LOCAL" "$ZSH_LOCAL_LINES"; fi
if [ -n "$FISH_LOCAL_LINES" ] && [ "$CHECK_ONLY" = 0 ]; then
    mkdir -p "$(dirname -- "$FISH_LOCAL")"
    { printf '# Generated by dotfiles/install.sh for %s — machine/user specific, gitignored.\n' "$TARGET_USER"
      printf '%s' "$FISH_LOCAL_LINES"; } > "$FISH_LOCAL"
    done_ "wrote $FISH_LOCAL"
elif [ -n "$FISH_LOCAL_LINES" ]; then printf '  [dry-run] would write %s:\n%s' "$FISH_LOCAL" "$FISH_LOCAL_LINES"; fi

# --- 4. Optional tool installation (delegate; never duplicate logic) -----------
note "Tool installation"
RUN_TOOLS=no
if [ "$WANT_TOOLS" = yes ]; then RUN_TOOLS=yes
elif [ "$WANT_TOOLS" = no ] || [ "$CHECK_ONLY" = 1 ]; then RUN_TOOLS=no
elif [ "$INTERACTIVE" = 1 ]; then
    if ask_yes_no "Install missing tools/plugins now via zsh/install.sh (apt/dnf/pacman + GitHub releases, may prompt for sudo)?" n; then RUN_TOOLS=yes; fi
fi
if [ "$RUN_TOOLS" = yes ]; then
    [ -x "$REPO_ROOT/zsh/install.sh" ] || chmod +x "$REPO_ROOT/zsh/install.sh" 2>/dev/null || true
    # Pass through HOME/XDG if targeting a different user under sudo.
    if [ "$TARGET_HOME" != "$HOME" ]; then
        HOME="$TARGET_HOME" XDG_CONFIG_HOME="$XDG_CONFIG_HOME_T" "$REPO_ROOT/zsh/install.sh" || warn "zsh/install.sh exited non-zero; check output above"
    else
        "$REPO_ROOT/zsh/install.sh" || warn "zsh/install.sh exited non-zero; check output above"
    fi
else
    skip_ "tool installation (run zsh/install.sh manually, or re-run ./install.sh --tools)"
fi

# --- 5. Summary -----------------------------------------------------------------
note "Summary"
printf '  linked: %s   backed up: %s   kept: %s\n' "$LINKED" "$BACKED_UP" "$KEPT"
[ "$BACKED_UP" -gt 0 ] && [ "$CHECK_ONLY" = 0 ] && printf '  backups: %s (manifest: %s)\n' "$BACKUP_DIR" "$MANIFEST"
[ -n "$LOCAL_NOTES" ] && printf '  recorded local env overrides:\n%s' "$LOCAL_NOTES"
for tool in zsh fish starship fzf eza fnm delta btop nvim zoxide direnv atuin lazygit deno cargo bun pnpm; do
    have "$tool" || printf '  [missing] %s — install it, then re-run ./install.sh (or ./install.sh --tools for zsh tools)\n' "$tool"
done
if [ "$CHECK_ONLY" = 1 ]; then echo "Dry run only (--check): nothing was installed, linked, backed up, or written."
else
    echo "Done. Start a new shell to pick everything up:  exec zsh   /   exec fish"
    echo "Restore a backup: remove the symlink, then copy back from ~/.dotfiles-backup/<timestamp>/ (see manifest.txt)."
fi

