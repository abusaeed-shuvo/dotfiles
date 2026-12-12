if status is-interactive
    # Use Debian/Ubuntu command-not-found handler for unknown commands
    if test -x /usr/bin/command-not-found
        function fish_command_not_found
            /usr/bin/command-not-found $argv
        end
    end

    # Starship custom prompt
    command -v starship &>/dev/null && starship init fish | source

    # Direnv + Zoxide
    command -v direnv &>/dev/null && direnv hook fish | source
    command -v zoxide &>/dev/null && zoxide init fish --cmd cd | source

    # Abbrs
    abbr lg lazygit
    abbr gd 'git diff'
    abbr ga 'git add .'
    abbr gc 'git commit -am'
    abbr gl 'git log'
    abbr gs 'git status'
    abbr gst 'git stash'
    abbr gsp 'git stash pop'
    abbr gp 'git push'
    abbr gpl 'git pull'
    abbr gsw 'git switch'
    abbr gsm 'git switch main'
    abbr gb 'git branch'
    abbr gbd 'git branch -d'
    abbr gco 'git checkout'
    abbr gsh 'git show'
    abbr glo 'git log --oneline --graph --all'

    abbr l ls
    abbr la 'ls -a'
    abbr lla 'ls -la'

    # Navigation & misc
    abbr .. 'cd ..'
    abbr ... 'cd ../..'
    abbr c clear

    # Custom colours
    # /usr/bin/cat ~/.local/state/caelestia/sequences.txt 2>/dev/null

    # For jumping between prompts in foot terminal
    function mark_prompt_start --on-event fish_prompt
        echo -en "\e]133;A\e\\"
    end

    # Custom fish config
    set -q XDG_CONFIG_HOME && set -l cConf $XDG_CONFIG_HOME/caelestia || set -l cConf $HOME/.config/caelestia
    source $cConf/user-config.fish 2>/dev/null

    # Android SDK environment variables
    set -Ux ANDROID_HOME $HOME/Android/Sdk
    set -Ux ANDROID_SDK_ROOT $ANDROID_HOME
    fish_add_path $ANDROID_HOME/platform-tools
    fish_add_path $ANDROID_HOME/cmdline-tools/latest/bin
end
