# ~/.bashrc: executed by bash(1) for non-login shells.
# see /usr/share/doc/bash/examples/startup-files (in the package bash-doc)
# for examples
#
# MODIFIED COPY: legacy commands remapped to modern counterparts with fallback

# Central shared environment (non-login interactive shells; .profile loads
# it first for login shells and env.sh's guard prevents duplicates).
if [ -z "${_SHELL_ENV_LOADED:-}" ] && [ -f "$HOME/.config/shell/env.sh" ]; then
  . "$HOME/.config/shell/env.sh"
fi

# fnm (Fast Node Manager) — must run BEFORE the interactive guard so that
# non-interactive shells (e.g. `bash -c`, scripts, agent tools) also get node/npm.
FNM_PATH="$HOME/.local/share/fnm"
if [ -d "$FNM_PATH" ]; then
  case ":$PATH:" in *":$FNM_PATH:"*) ;; *) export PATH="$FNM_PATH:$PATH" ;; esac
  shell_name="bash"
  eval "$(fnm env --shell bash)"
fi

# If not running interactively, don't do anything
case $- in
*i*) ;;
*) return ;;
esac

# don't put duplicate lines or lines starting with space in the history.
# See bash(1) for more options
HISTCONTROL=ignoreboth

# append to the history file, don't overwrite it
shopt -s histappend

# for setting history length see HISTSIZE and HISTFILESIZE in bash(1)
HISTSIZE=1000
HISTFILESIZE=2000

# check the window size after each command and, if necessary,
# update the values of LINES and COLUMNS.
shopt -s checkwinsize

# If set, the pattern "**" used in a pathname expansion context will
# match all files and zero or more directories and subdirectories.
#shopt -s globstar

# make less more friendly for non-text input files, see lesspipe(1)
[ -x /usr/bin/lesspipe ] && eval "$(SHELL=/bin/sh lesspipe)"

# set variable identifying the chroot you work in (used in the prompt below)
if [ -z "${debian_chroot:-}" ] && [ -r /etc/debian_chroot ]; then
  debian_chroot=$(cat /etc/debian_chroot)
fi

# set a fancy prompt (non-color, unless we know we "want" color)
case "$TERM" in
xterm-color | *-256color) color_prompt=yes ;;
esac

# uncomment for a colored prompt, if the terminal has the capability; turned
# off by default to not distract the user: the focus in a terminal window
# should be on the output of commands, not on the prompt
#force_color_prompt=yes

if [ -n "$force_color_prompt" ]; then
  if [ -x /usr/bin/tput ] && tput setaf 1 >&/dev/null; then
    # We have color support; assume it's compliant with Ecma-48
    # (ISO/IEC-6429). (Lack of such support is extremely rare, and such
    # a case would tend to support setf rather than setaf.)
    color_prompt=yes
  else
    color_prompt=
  fi
fi

if [ "$color_prompt" = yes ]; then
  PS1='${debian_chroot:+($debian_chroot)}\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\w\[\033[00m\]\$ '
else
  PS1='${debian_chroot:+($debian_chroot)}\u@\h:\w\$ '
fi
unset color_prompt force_color_prompt

# If this is an xterm set the title to user@host:dir
case "$TERM" in
xterm* | rxvt*)
  PS1="\[\e]0;${debian_chroot:+($debian_chroot)}\u@\h: \w\a\]$PS1"
  ;;
*) ;;
esac

# enable color support of ls and also add handy aliases
if [ -x /usr/bin/dircolors ]; then
  test -r ~/.dircolors && eval "$(dircolors -b ~/.dircolors)" || eval "$(dircolors -b)"

  # Modern ls using eza (fallback to ls --color=auto)
  ls() {
    if command -v eza >/dev/null 2>&1; then
      command eza --color=auto --git --icons --group-directories-first "$@"
    else
      command ls --color=auto "$@"
    fi
  }

  # Modern grep using ripgrep (fallback to grep --color=auto)
  grep() {
    if command -v rg >/dev/null 2>&1; then
      command rg --color=auto "$@"
    else
      command grep --color=auto "$@"
    fi
  }
  #alias dir='dir --color=auto'
  #alias vdir='vdir --color=auto'

  #alias fgrep='fgrep --color=auto'
  #alias egrep='egrep --color=auto'
fi

# colored GCC warnings and errors
#export GCC_COLORS='error=01;31:warning=01;35:note=01;36:caret=01;32:locus=01:quote=01'

# some more ls aliases
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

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

# Add an "alert" alias for long running commands.  Use like so:
#   sleep 10; alert
alias alert='notify-send --urgency=low -i "$([ $? = 0 ] && echo terminal || echo error)" "$(history|tail -n1|sed -e '\''s/^\s*[0-9]\+\s*//;s/[;&|]\s*alert$//'\'')"'

# Alias definitions.
# You may want to put all your additions into a separate file like
# ~/.bash_aliases, instead of adding them here directly.
# See /usr/share/doc/bash-doc/examples in the bash-doc package.

if [ -f ~/.bash_aliases ]; then
  . ~/.bash_aliases
fi

# enable programmable completion features (you don't need to enable
# this, if it's already enabled in /etc/bash.bashrc and /etc/profile
# sources /etc/bash.bashrc).
if ! shopt -oq posix; then
  if [ -f /usr/share/bash-completion/bash_completion ]; then
    . /usr/share/bash-completion/bash_completion
  elif [ -f /etc/bash_completion ]; then
    . /etc/bash_completion
  fi
fi

eval "$(starship init bash)"

bind "set menu-complete-display-prefix on"

# Deno shell completion (deno env/PATH come from env.sh)
[ -f "$HOME/.local/share/bash-completion/completions/deno.bash" ] && . "$HOME/.local/share/bash-completion/completions/deno.bash"

# NOTE: shared PATH/env (composer, bun, pnpm, Android, kilo, opencode, cargo,
# deno, nix) now lives in ~/.config/shell/env.sh; the former duplicated tail
# blocks that were here were removed 2026-12-15 (backup kept).
