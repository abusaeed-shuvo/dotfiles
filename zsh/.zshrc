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
# oh-my-zsh aliases `ls` and `grep`, so unalias them first.
unalias ls grep 2>/dev/null
ls() {
    if command -v eza >/dev/null 2>&1; then
        command eza --color=auto --git --icons --group-directories-first "$@"
    else
        command ls --color=auto "$@"
    fi
}

# Modern cat using bat
cat() {
    if command -v batcat >/dev/null 2>&1; then
        command batcat "$@"
    elif command -v bat >/dev/null 2>&1; then
        command bat "$@"
    else
        command cat "$@"
    fi
}

# Modern grep using ripgrep
grep() {
    if command -v rg >/dev/null 2>&1; then
        command rg --color=auto "$@"
    else
        command grep --color=auto "$@"
    fi
}

# Modern du using dust
du() {
    if command -v dust >/dev/null 2>&1; then
        command dust "$@"
    else
        command du "$@"
    fi
}

# Modern find using fd / fdfind
find() {
    if command -v fdfind >/dev/null 2>&1; then
        command fdfind "$@"
    elif command -v fd >/dev/null 2>&1; then
        command fd "$@"
    else
        command find "$@"
    fi
}

# Modern ps using procs
ps() {
    if command -v procs >/dev/null 2>&1; then
        command procs "$@"
    else
        command ps "$@"
    fi
}

# Modern top / htop using btop
top() {
    if command -v btop >/dev/null 2>&1; then
        command btop "$@"
    else
        command top "$@"
    fi
}
htop() {
    if command -v btop >/dev/null 2>&1; then
        command btop "$@"
    else
        command htop "$@"
    fi
}

# Modern df using duf
df() {
    if command -v duf >/dev/null 2>&1; then
        command duf "$@"
    else
        command df "$@"
    fi
}

# Modern curl using xh
curl() {
    if command -v xh >/dev/null 2>&1; then
        command xh "$@"
    else
        command curl "$@"
    fi
}

# Modern ping using gping
ping() {
    if command -v gping >/dev/null 2>&1; then
        command gping "$@"
    else
        command ping "$@"
    fi
}

# Modern traceroute using mtr
traceroute() {
    if command -v mtr >/dev/null 2>&1; then
        command mtr "$@"
    else
        command traceroute "$@"
    fi
}

# Modern sed find/replace using sd
sed() {
    if command -v sd >/dev/null 2>&1; then
        command sd "$@"
    else
        command sed "$@"
    fi
}

# Modern hex dump using hexyl
xxd() {
    if command -v hexyl >/dev/null 2>&1; then
        command hexyl "$@"
    else
        command xxd "$@"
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
ABBR_QUIETER=1
if (( ${+functions[abbr]} )); then
    abbr --force lg='lazygit'
    abbr --force gd='gitdiff'
    abbr --force ga='git add .'
    abbr --force gc='git commit -am'
    abbr --force gl='git log'
    abbr --force gs='git status'
    abbr --force gst='git stash'
    abbr --force gsp='git stash pop'
    abbr --force gp='git push'
    abbr --force gpl='git pull'
    abbr --force gsw='git switch'
    abbr --force gsm='git switch main'
    abbr --force gb='git branch'
    abbr --force gbd='git branch -d'
    abbr --force gco='git checkout'
    abbr --force gsh='git show'
    abbr --force glo='git log --oneline --graph --all'
    abbr --force l='ls'
    abbr --force la='ls -a'
    abbr --force lla='ls -la'
    abbr --force lt='ls --tree'
    abbr --force ..='cd ..'
    abbr --force ...='cd ../..'
    abbr --force c='clear'
fi

# completions
fpath=(~/.zsh/zsh-completions/src $fpath)

# completion styling
zstyle ':autosuggest:*' completer _complete _history
zstyle ':completion:*' menu select=long-list
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' group-name ''
zstyle ':completion:*' use-cache on
zstyle ':completion:*' cache-path ~/.cache/zsh/



# History search like fish
bindkey '^R' history-incremental-search-backward
bindkey '^I' autosuggest-accept
# Substring history search on arrows (fish-like), if plugin loaded
if (( ${+widgets[history-substring-search-up]} )); then
    bindkey '^[[A' history-substring-search-up
    bindkey '^[[B' history-substring-search-down
    bindkey '^P' history-substring-search-up
    bindkey '^N' history-substring-search-down
fi
# Ctrl-R becomes atuin/fzf fuzzy search when those tools are installed
# (atuin init below / oh-my-zsh fzf plugin rebind it automatically).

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
