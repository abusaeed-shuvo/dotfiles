function cowfortune --description 'Random cow saying a fortune, colored with lolcat'
    if not type -q fortune; or not type -q cowsay
        echo "fortune or cowsay not found."
        echo "Tip: install both for a nicer greeting."
        return
    end

    # Get available cows dynamically (skip header word)
    set -l cows (cowsay -l | string split ' ')[2..]

    # Fallback if something goes wrong
    if test (count $cows) -eq 0
        set cows default
    end

    set -l selected_cow $cows[(random 1 (count $cows))]
    fortune | cowsay -f $selected_cow | lolcat
end