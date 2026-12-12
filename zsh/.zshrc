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
alias l='ls -l'
alias la='ls -a'
alias lla='ls -la'
alias lt='ls --tree'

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
alias gd='gitdiff'

# Navigation
alias ..='cd ..'
alias ...='cd ../..'
alias c='clear'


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

export PATH="$HOME/.config/composer/vendor/bin:$HOME/opt/cross/bin:$PATH"


eval # ZSH has a quirk where `preexec` is only run if a command is actually run (i.e
# pressing ENTER at an empty command line will not cause preexec to fire). This
# can cause timing issues, as a user who presses "ENTER" without running a command
# will see the time to the start of the last command, which may be very large.

# To fix this, we create STARSHIP_START_TIME upon preexec() firing, and destroy it
# after drawing the prompt. This ensures that the timing for one command is only
# ever drawn once (for the prompt immediately after it is run).

zmodload zsh/parameter  # Needed to access jobstates variable for STARSHIP_JOBS_COUNT

# Defines a function `__starship_get_time` that sets the time since epoch in millis in STARSHIP_CAPTURED_TIME.
if [[ $ZSH_VERSION == ([1-4]*) ]]; then
    # ZSH <= 5; Does not have a built-in variable so we will rely on Starship's inbuilt time function.
    __starship_get_time() {
        STARSHIP_CAPTURED_TIME=$(/usr/bin/starship time)
    }
else
    zmodload zsh/datetime
    zmodload zsh/mathfunc
    __starship_get_time() {
        (( STARSHIP_CAPTURED_TIME = int(rint(EPOCHREALTIME * 1000)) ))
    }
fi

# The two functions below follow the naming convention `prompt_<theme>_<hook>`
# for compatibility with Zsh's prompt system. See
# https://github.com/zsh-users/zsh/blob/2876c25a28b8052d6683027998cc118fc9b50157/Functions/Prompts/promptinit#L155

# Runs before each new command line.
prompt_starship_precmd() {
    # Save the status, because subsequent commands in this function will change $?
    STARSHIP_CMD_STATUS=$? STARSHIP_PIPE_STATUS=(${pipestatus[@]})

    # Calculate duration if a command was executed
    if (( ${+STARSHIP_START_TIME} )); then
        __starship_get_time && (( STARSHIP_DURATION = STARSHIP_CAPTURED_TIME - STARSHIP_START_TIME ))
        unset STARSHIP_START_TIME
    # Drop status and duration otherwise
    else
        unset STARSHIP_DURATION STARSHIP_CMD_STATUS STARSHIP_PIPE_STATUS
    fi

    # Use length of jobstates array as number of jobs. Expansion fails inside
    # quotes so we set it here and then use the value later on.
    STARSHIP_JOBS_COUNT=${#jobstates}
}

# Runs after the user submits the command line, but before it is executed and
# only if there's an actual command to run
prompt_starship_preexec() {
    __starship_get_time && STARSHIP_START_TIME=$STARSHIP_CAPTURED_TIME
}

# Add hook functions
autoload -Uz add-zsh-hook
add-zsh-hook precmd prompt_starship_precmd
add-zsh-hook preexec prompt_starship_preexec

# Set up a function to redraw the prompt if the user switches vi modes
starship_zle-keymap-select() {
    zle reset-prompt
}

## Check for existing keymap-select widget.
# zle-keymap-select is a special widget so it'll be "user:fnName" or nothing. Let's get fnName only.
__starship_preserved_zle_keymap_select=${widgets[zle-keymap-select]#user:}
if [[ -z $__starship_preserved_zle_keymap_select ]]; then
    zle -N zle-keymap-select starship_zle-keymap-select;
else
    # Define a wrapper fn to call the original widget fn and then Starship's.
    starship_zle-keymap-select-wrapped() {
        $__starship_preserved_zle_keymap_select "$@";
        starship_zle-keymap-select "$@";
    }
    zle -N zle-keymap-select starship_zle-keymap-select-wrapped;
fi

export STARSHIP_SHELL="zsh"

# Set up the session key that will be used to store logs
STARSHIP_SESSION_KEY="$RANDOM$RANDOM$RANDOM$RANDOM$RANDOM"; # Random generates a number b/w 0 - 32767
STARSHIP_SESSION_KEY="${STARSHIP_SESSION_KEY}0000000000000000" # Pad it to 16+ chars.
export STARSHIP_SESSION_KEY=${STARSHIP_SESSION_KEY:0:16}; # Trim to 16-digits if excess.

VIRTUAL_ENV_DISABLE_PROMPT=1

setopt promptsubst

PROMPT='$('/usr/bin/starship' prompt --terminal-width="$COLUMNS" --keymap="${KEYMAP:-}" --status="$STARSHIP_CMD_STATUS" --pipestatus="${STARSHIP_PIPE_STATUS[*]}" --cmd-duration="${STARSHIP_DURATION:-}" --jobs="$STARSHIP_JOBS_COUNT")'
RPROMPT='$('/usr/bin/starship' prompt --right --terminal-width="$COLUMNS" --keymap="${KEYMAP:-}" --status="$STARSHIP_CMD_STATUS" --pipestatus="${STARSHIP_PIPE_STATUS[*]}" --cmd-duration="${STARSHIP_DURATION:-}" --jobs="$STARSHIP_JOBS_COUNT")'
PROMPT2="$(/usr/bin/starship prompt --continuation)"
# fnm
FNM_PATH="/home/abusaeed/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  export PATH="$FNM_PATH:$PATH"
  shell_name="zsh"
  eval "$(fnm env --shell $shell_name)"
fi
