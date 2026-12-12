function grep --description 'ripgrep replacement for grep'
    if type -q rg
        rg --color=auto $argv
    else
        command grep --color=auto $argv
    end
end