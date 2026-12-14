typeset -U path

# ~/.local/bin is normally added by the system profile, but ensure it here
# so non-login setups still get user-local binaries. typeset -U dedupes.
export PATH="$HOME/.local/bin:$HOME/.config/composer/vendor/bin:$HOME/opt/cross/bin:$PATH"

[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"

if [ -e "$HOME/.nix-profile/etc/profile.d/nix.sh" ]; then . "$HOME/.nix-profile/etc/profile.d/nix.sh"; fi # added by Nix installer
