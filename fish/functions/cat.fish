function cat --description 'bat replacement for cat'
    if type -q batcat
        batcat $argv
    else if type -q bat
        bat $argv
    else
        command cat $argv
    end
end