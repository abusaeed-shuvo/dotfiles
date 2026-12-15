# ~/.profile: executed by the command interpreter for login shells.
# This file is not read by bash(1), if ~/.bash_profile or ~/.bash_login
# exists. (Neither exists here, so bash login falls through to this file.)
# see /usr/share/doc/bash/examples/startup-files for examples.

#umask 022

# Central shared environment (POSIX): PATH ($HOME/bin, $HOME/.local/bin,
# PNPM, Bun, Cargo/Deno/Nix env files, ...) + private env.local.sh if present.
# Loaded before .bashrc; env.sh guards against double-sourcing.
if [ -f "$HOME/.config/shell/env.sh" ]; then
    . "$HOME/.config/shell/env.sh"
fi

# if running bash
if [ -n "$BASH_VERSION" ]; then
    if [ -f "$HOME/.bashrc" ]; then
	. "$HOME/.bashrc"
    fi
fi

# Added by Toolbox App
case ":$PATH:" in
    *":$HOME/.local/share/JetBrains/Toolbox/scripts:"*) ;;
    *) [ -d "$HOME/.local/share/JetBrains/Toolbox/scripts" ] && PATH="$PATH:$HOME/.local/share/JetBrains/Toolbox/scripts" ;;
esac
export PATH

# Make non-interactive bash shells (bash -c, scripts, agent tools) load fnm/node
export BASH_ENV="$HOME/.bash_env"
