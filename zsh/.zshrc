# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:/usr/local/bin:$PATH
#
# MODIFIED COPY: legacy commands remapped to modern counterparts with fallback

export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="agnosterzak"

plugins=(
    git
    fzf
    command-not-found
    zsh-completions
    zsh-autosuggestions
    zsh-syntax-highlighting
    fzf-tab
    history-substring-search
    zsh-abbr
)


# Fortune Greeting
cowfortune() {
    if command -v fortune >/dev/null && command -v cowsay >/dev/null; then
        cows=($(cowsay -l | tail -n +2))
        [ ${#cows[@]} -eq 0 ] && cows=(default)
        selected_cow=${cows[$RANDOM % ${#cows[@]}]}
        fortune | cowsay -f "$selected_cow" | lolcat
    fi
}



source $ZSH/oh-my-zsh.sh

# History (fish-like: shared across terminals, deduped, big)
export HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt extended_history hist_expire_dups_first hist_ignore_dups hist_ignore_space hist_find_no_dups hist_save_no_dups share_history




# Display Pokemon-colorscripts
# Project page: https://gitlab.com/phoneybadger/pokemon-colorscripts#on-other-distros-and-macos
# pokemon-colorscripts --no-title -s -r #without fastfetch
# pokemon-colorscripts --no-title -s -r | fastfetch -c $HOME/.config/fastfetch/config-pokemon.jsonc --logo-type file-raw --logo-height 10 --logo-width 5 --logo -

# fastfetch. Will be disabled if above colorscript was chosen to install
# fastfetch -c $HOME/.config/fastfetch/config-compact.jsonc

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

# Modern htop using btop (htop has no batch mode; safe mapping)
htop() {
    if command -v btop >/dev/null 2>&1; then
        command btop "$@"
    else
        command htop "$@"
    fi
}

# Modern editor nvim
vim() {
    if command -v nvim >/dev/null 2>&1; then
        command nvim "$@"
    else
        command vim "$@"
    fi
}
vi() {
    if command -v nvim >/dev/null 2>&1; then
        command nvim "$@"
    else
        command vi "$@"
    fi
}

# Modern git diff via delta
gitdiff() {
    if command -v delta >/dev/null 2>&1; then
        git diff --color=always "$@" | delta
    else
        git diff "$@"
    fi
}

# Navigation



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
zstyle ':autosuggest:*' completer _complete _history
zstyle ':completion:*' menu select=long-list
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/



# Keybindings (2026-12-14 cleanup, audit §5):
# - Tab completes via fzf-tab (fallback complete-word). Previously Tab was
#   bound to autosuggest-accept, which disabled completion entirely;
#   accept autosuggestions with Right-arrow / End instead (plugin default).
# - Ctrl-R: atuin init (below) rebinds it to atuin-search, overriding the
#   plain history search bound here as the no-atuin fallback.
# - Up/Down arrows: atuin-up-search wins for Up (bound by atuin init);
#   Down has no atuin widget in 18.8.0, so it uses history-substring-search.
#   Both cursor modes are bound below: normal CSI (^[[A/^[[B) and
#   application-mode SS3 (^[OA/^[OB — ESC O A, what terminals actually send
#   in application cursor mode; note no '['). Re-asserted after atuin init.
# - Ctrl-P/Ctrl-N: history-substring-search (fish-like substring match).
if (( ${+widgets[fzf-tab-complete]} )); then
    bindkey '^I' fzf-tab-complete
else
    bindkey '^I' complete-word
fi
bindkey '^R' history-incremental-search-backward
if (( ${+widgets[history-substring-search-up]} )); then
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^[OA' history-substring-search-up
    bindkey '^[OB' history-substring-search-down
    bindkey '^[[OA' history-substring-search-up
    bindkey '^[[OB' history-substring-search-down
    bindkey '^P' history-substring-search-up
    bindkey '^N' history-substring-search-down
fi

export PATH="$HOME/.config/composer/vendor/bin:$HOME/opt/cross/bin:$PATH"



# Starship prompt (guarded one-liner, same pattern as fish config)
if command -v starship >/dev/null 2>&1; then
    eval "$(starship init zsh)"
fi
VIRTUAL_ENV_DISABLE_PROMPT=1
# fnm
FNM_PATH="/home/abusaeed/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="$FNM_PATH:$PATH"
  shell_name="zsh"
  eval "$(fnm env --shell $shell_name)"
fi

# Zoxide + Direnv + Atuin (guarded; mirrors fish config — install via zsh/install.sh)
command -v zoxide >/dev/null 2>&1 && eval "$(zoxide init zsh --cmd cd)"
command -v direnv >/dev/null 2>&1 && eval "$(direnv hook zsh)"
command -v atuin >/dev/null 2>&1 && eval "$(atuin init zsh)"

# Arrow symmetry after atuin init (audit §5): Up = atuin-up-search (bound
# by atuin init in emacs/viins/vicmd, incl. application-mode ^[OA) — the
# early block above bound ^[OA in main/emacs too, so re-assert Atuin's Up
# here where its widget exists (viins/vicmd variants are Atuin's own).
# Atuin 18.8.0 has no down-search widget, so bind Down to
# history-substring-search-down in every keymap, both cursor modes
# (CSI ^[[B and SS3 ^[OB) — only if the widget exists.
# Ctrl-R stays atuin-search (bound by atuin init above).
if (( ${+widgets[atuin-up-search]} )); then
    bindkey -M emacs '^[[A' atuin-up-search
    bindkey -M emacs '^[OA' atuin-up-search
fi
if (( ${+widgets[history-substring-search-down]} )); then
    bindkey -M emacs '^[[B' history-substring-search-down
    bindkey -M emacs '^[OB' history-substring-search-down
    bindkey -M vicmd '^[[B' history-substring-search-down
    bindkey -M vicmd '^[OB' history-substring-search-down
    if (( ${+widgets[history-substring-search-down-viins]} )); then
        bindkey -M viins '^[[B' history-substring-search-down-viins
        bindkey -M viins '^[OB' history-substring-search-down-viins
    else
        bindkey -M viins '^[[B' history-substring-search-down
        bindkey -M viins '^[OB' history-substring-search-down
    fi
fi

# Dedupe PATH (keep first occurrence; .zshenv/.zshrc prepends can repeat across login/nesting)
typeset -U path
