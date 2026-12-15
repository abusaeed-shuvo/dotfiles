# Dotfiles & Shell Styles

This repository contains my personal **shell design**, **prompt configuration**, and other **UI / terminal styles** that I use across my systems.

I keep these files here so I can easily sync my setup between devices.

- `zsh/` — zsh config (`.zshrc`, `.zshenv`, `.zprofile`), installer, and
  the tracked `zsh-abbr/user-abbreviations` file.
- `starship/` — Starship prompt config (`starship.toml`).
- `fish/` — fish config (kept in sync manually; not touched by zsh work).

## Setup (zsh + starship)

1. Clone this repo and run the installer (idempotent; safe to re-run):

   ```sh
   zsh/install.sh            # install tools/plugins and link configs
   zsh/install.sh --check    # dry run: only report what is missing
   ```

   The installer supports **apt** (Debian/Ubuntu/Mint, primary/tested),
   **dnf** (Fedora/RHEL), and **pacman** (Arch; dnf/pacman branches are
   kept but untested). It never overwrites an existing regular file in
   `$HOME` — if a live config is a separate copy rather than a symlink,
   it is left untouched and reported as `[keep]`; replace it manually
   (or delete it and re-run) to switch to symlinks. Prerequisites
   (`zsh`, `git`, `curl`) are installed/checked first. On IPv4-only
   networks, pass extra apt options via `APT_OPTS`, e.g.
   `APT_OPTS='-o Acquire::ForceIPv4=true' zsh/install.sh` (not hardcoded).
   A failing `apt-get update` (e.g. an unrelated third-party repo) warns
   but does not skip installs. Tool order: distro package → prebuilt
   GitHub release binary → `cargo install` only as an explicit last
   resort for Rust tools (atuin, zoxide) with `CARGO_BUILD_JOBS=2` and a
   RAM warning — never compile by default. On Debian/Ubuntu, if `batcat`
   exists without `bat` (and `fdfind` without `fd`), the installer links
   `~/.local/bin/bat -> batcat` and `~/.local/bin/fd -> fdfind`.

2. Dependencies installed/checked by `install.sh`:

   | Tool | Purpose |
   |---|---|
   | zsh, git, curl | prerequisites (installer, clones, downloads) |
   | oh-my-zsh | plugin framework |
   | starship | prompt |
   | fzf | Ctrl-R/Ctrl-T widgets (Go; distro pkg or GitHub release) |
   | eza | `ls` replacement, fzf-tab `cd` preview |
   | fnm | Node version manager (`--use-on-cd`) |
   | delta | `git diff` pager/filter (see below) |
   | btop | `top` alias target |
   | nvim | `EDITOR`/`VISUAL`, `vim`/`vi` aliases |
   | zoxide | fish-style `cd <partial>` jumping |
   | direnv | per-directory environments |
   | atuin | fuzzy history search on Ctrl-R |
   | lazygit | `lg` abbreviation target (Go) |

   Custom oh-my-zsh plugins cloned into `$ZSH/custom/plugins`: `zsh-abbr`
   (fish-style abbreviations; `user-abbreviations` is linked from
   `zsh/zsh-abbr/`), `fzf-tab`, `zsh-autosuggestions`,
   `zsh-syntax-highlighting`, `zsh-completions`.

3. Open a new zsh session (or run `exec zsh`).

## Optional: delta for `git diff`

The zsh config no longer ships a `gitdiff()` wrapper. To get delta's pager
and diff-filter globally, add to `~/.gitconfig` (not managed by this repo):

```ini
[core]
	pager = delta
[interactive]
	diffFilter = delta --color-only
```

## Local overrides

`~/.zshrc.local` (gitignored — see `.gitignore`) is sourced at the end of
`zsh/.zshrc` for machine-specific tweaks that should not be committed.

## License

See [LICENSE](LICENSE) (MIT).
