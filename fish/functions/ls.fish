# ──────────────────────────────
# Modern ls using eza
# ──────────────────────────────
function ls --wraps=ls --description 'eza replacement'
    if type -q eza
        eza --color=auto --git --icons --group-directories-first $argv
    else
        command ls --color=auto $argv
    end
end