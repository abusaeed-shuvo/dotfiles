# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH
#
# MODIFIED COPY: legacy commands remapped to modern counterparts with fallback

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME=""

# Plugin order (verified against upstream docs):
# - zsh-syntax-highlighting must load BEFORE history-substring-search:
#   the history-substring-search README requires it to be sourced after
#   syntax-highlighting, otherwise its Up/Down widgets get wrong-priority
#   highlighting/overwriting.
# - fzf-tab loads before widget-wrapping plugins that rebind completion
#   (zsh-autosuggestions) so fzf-tab's completion widget wins on Tab.
# - zsh-abbr loads early so abbreviations are registered before keybindings.
plugins=(git fzf command-not-found zsh-completions zsh-abbr
         fzf-tab zsh-autosuggestions zsh-syntax-highlighting
         history-substring-search)

# Verified: the old `zstyle ':autosuggest:*' completer ...` is not read by
# zsh-autosuggestions (no such zstyle in its source). Strategy is set via:
ZSH_AUTOSUGGEST_STRATEGY=(history completion)

# EDITOR/VISUAL come from ~/.config/shell/env.sh (sourced by .zshenv):
# nvim if available else vim, only when unset by the caller.

# Skip OMZ compaudit (security check that warns on insecure completion dirs).
# Tradeoff: faster compinit, but insecure fpath dirs are no longer flagged.
# Remove this line if you prefer the check.
ZSH_DISABLE_COMPFIX=true

source $ZSH/oh-my-zsh.sh

# History (fish-like: shared across terminals, deduped, big)
export HISTFILE="$HOME/.zsh_history"
HISTSIZE=60000
SAVEHIST=50000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_find_no_dups hist_save_no_dups share_history




# Set-up icons for files/directories in terminal using eza
# NOTE: zsh forbids defining a function that shadows an existing alias.
# oh-my-zsh aliases `ls`, so unalias it first.
# NOTE: incompatible wrappers for cat/grep/du/find/ps/top/df/curl/ping/
# traceroute/sed/xxd were removed in the 2026-12-14 cleanup (audit §4):
# their replacements reject common flags (curl -o, grep -E, du -sh,
# df -h, top -b, cat -v). Use the modern tools under their real names
# (batcat, rg, dust, fdfind, procs, duf, xh, gping, mtr, sd, hexyl).
unalias ls 2>/dev/null
ls() {
    if command -v eza >/dev/null 2>&1; then
        command eza --color=auto --git --icons --group-directories-first "$@"
    else
        command ls --color=auto "$@"
    fi
}

# Load-time aliases (cheap guards; no per-invocation function overhead).
# btop is aliased to `top`, NOT `htop`: btop does not accept htop's flags.
(( $+commands[nvim] )) && alias vim=nvim vi=nvim
if (( $+commands[btop] )); then alias top=btop; fi

# Abbreviations (fish-style: expand in place; mirrors ~/.config/fish/config.fish)
# Requires zsh-abbr plugin — run zsh/install.sh if missing.
# --force: overwrite persisted user-abbreviations; ABBR_QUIETER keeps startup silent.
# NOTE (startup opt): do NOT re-add per-abbreviation `abbr --force` calls here.
# Each call takes the zsh-job-queue lock + rewrites the persisted file (~20ms each,
# ~490ms for 24). The plugin auto-loads ~/.config/zsh-abbr/user-abbreviations
# at init, which already contains all 24 abbreviations below. Edit that file
# (or run `abbr add ...` interactively) to change them.

# completions: provided by OMZ zsh-completions plugin (already in fpath before compinit);
# the former duplicate ~/.zsh/zsh-completions/src prepend here ran after compinit and had no effect.

# completion styling
zstyle ':completion:*' menu no
zstyle ':completion:*:descriptions' format '[%d]'
zstyle ':completion:complete:*:options' sort false
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --color=always $realpath'
zstyle ':fzf-tab:*' switch-group '<' '>'
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/



# Keybindings (2026-12-14 cleanup, audit §5):
# - Tab completes via fzf-tab (fallback complete-word). Previously Tab was
#   bound to autosuggest-accept, which disabled completion entirely;
#   accept autosuggestions with Right-arrow / End instead (plugin default).
# - Ctrl-R: bound by atuin init (below, --disable-up-arrow keeps Ctrl-R
#   on atuin without stealing Up). Without atuin, Ctrl-R falls back to
#   the fzf OMZ plugin's fzf widget (fzf-history-widget), NOT zsh's
#   default history-incremental-search-backward, because the fzf plugin
#   is loaded above.
# - Up/Down arrows: history-substring-search (atuin is told not to bind
#   Up). Bound below in normal CSI (^[[A/^[[B), application-mode SS3
#   (^[OA/^[OB — ESC O A, no '['), and via terminfo kcuu1/kcud1.
# - Ctrl-P/Ctrl-N: history-substring-search (fish-like substring match).
if (( ${+widgets[fzf-tab-complete]} )); then
    bindkey '^I' fzf-tab-complete
else
    bindkey '^I' complete-word
fi
if (( ${+widgets[history-substring-search-up]} )); then
    # Terminfo cursor keys (adapt to terminal cursor mode) + plain CSI forms.
    [[ -n "${terminfo[kcuu1]}" ]] && bindkey "${terminfo[kcuu1]}" history-substring-search-up
    [[ -n "${terminfo[kcud1]}" ]] && bindkey "${terminfo[kcud1]}" history-substring-search-down
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^[OA' history-substring-search-up
    bindkey '^[OB' history-substring-search-down
    bindkey '^P' history-substring-search-up
    bindkey '^N' history-substring-search-down
fi

# PATH additions (composer, ~/opt/cross/bin, ~/.local/bin) live in .zshenv.



# --- Cached tool init -------------------------------------------------------
# `eval "$(tool init zsh)"` forks the tool on every startup. _cached_eval
# runs the tool once, stores its output in ~/.cache/zsh/, and sources the
# cache afterwards; it regenerates when the binary (or this file) is newer
# than the cache, or the cache is missing/empty. Failed runs leave no cache.
# Only for tools whose init output is static (starship, zoxide, direnv,
# atuin — atuin generates its session id when the script is sourced).
# fnm is deliberately NOT cached: `fnm env` creates a new per-shell
# FNM_MULTISHELL_PATH directory on every call, so a cached copy makes all
# terminals share one path and `fnm use` in one changes node in all.
_cached_eval() {
    local name="$1" bin="$2"; shift 2
    (( $+commands[$bin] )) || return 0
    local dir="${XDG_CACHE_HOME:-$HOME/.cache}/zsh"
    local key="${${(j:_:)@}//[^[:alnum:]]/_}"
    local file="$dir/$name-$key.zsh" binpath="$commands[$bin]"
    if [[ ! -s $file || $file -ot $binpath || $file -ot ${${(%):-%x}:A} ]]; then
        mkdir -p -- "$dir"
        if ! command "$bin" "$@" >| "$file.tmp" 2>/dev/null; then
            rm -f -- "$file.tmp"; return 0
        fi
        mv -f -- "$file.tmp" "$file"
    fi
    source "$file"
}
zstyle ':omz:update' mode disabled

VIRTUAL_ENV_DISABLE_PROMPT=1
FNM_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/fnm"
[[ -d $FNM_PATH ]] && export PATH="$FNM_PATH:$PATH"
(( $+commands[fnm] )) && eval "$(fnm env --shell zsh --use-on-cd)"

_cached_eval starship starship init zsh
_cached_eval zoxide zoxide init zsh --cmd cd
_cached_eval direnv direnv hook zsh
# --disable-up-arrow: Up stays on history-substring-search; Ctrl-R stays atuin.
_cached_eval atuin atuin init zsh --disable-up-arrow


# Dedupe PATH (keep first occurrence; .zshenv/.zshrc prepends can repeat across login/nesting)
typeset -U path

# Local overrides (machine-specific; not committed).
if [[ -r ~/.zshrc.local ]]; then source ~/.zshrc.local; fi
