# Dotfiles & Shell Styles

This repository contains my personal **shell design**, **prompt configuration**, and other **UI / terminal styles** that I use across my systems.

I keep these files here so I can easily sync my setup between devices.

- `zsh/` — zsh config (`.zshrc`, `.zshenv`, `.zprofile`), installer, and
  the tracked `zsh-abbr/user-abbreviations` file.
- `starship/` — Starship prompt config (`starship.toml`).
- `shell/` — central cross-shell environment: `env.sh` is the single
  source of truth for shared vars/PATH (POSIX), sourced by zsh/bash/sh;
  `fish/conf.d/environment.fish` mirrors it natively for fish.
  Private values go in live-only `~/.config/shell/env.local.sh` /
  `env.local.fish` (chmod 600, **never** in this repo) — loaded
  automatically, never committed.
- `bash/` — `.bashrc`, `.profile`, `.bash_env` (linked by `./install.sh`).
- `fish/` — fish config (linked per-file by `./install.sh`; fish's own
  state such as `fish_variables` stays out of the repo).
- `./install.sh` — portable, interactive installer for the whole repo
  (see below).

## Setup (any user — start here)

```sh
git clone https://github.com/abusaeed-shuvo/dotfiles.git ~/dotfiles && cd ~/dotfiles
./install.sh            # interactive: confirm user/home, back up + link, probe env dirs
./install.sh --check    # dry run: report only, change nothing
./install.sh --yes      # non-interactive: backup + link, skip tool installs
./install.sh --tools    # non-interactive and also install missing zsh tools
```

`./install.sh` never hardcodes a username: it detects the target user/home
(`$USER`/`$HOME`, or `$SUDO_USER` under `sudo`), lets you confirm or override
them, then:

- **Backs up first** — any existing config that isn't already a link to this
  repo is moved to `~/.dotfiles-backup/<timestamp>/` (with a `manifest.txt`)
  before being replaced by a symlink. Nothing is overwritten in place, and
  re-running is idempotent.
- **Links everything** — `~/.zshrc`, `~/.zshenv`, `~/.zprofile`,
  `~/.config/zsh-abbr/user-abbreviations`, `~/.config/starship.toml`,
  `~/.profile`, `~/.bashrc`, `~/.bash_env`, `~/.config/shell/env.sh`, and
  each tracked file under `fish/` into `~/.config/fish/`.
- **Probes optional tools/dirs** (Android SDK/NDK, Deno, Rust, Nix, Bun,
  pnpm, fnm, Kilo, OpenCode, Lua language server, Composer, …). Tracked
  configs guard every optional source/`PATH` entry with `[ -d … ]` /
  `[ -f … ]`, so a missing app never breaks shell startup. If something is
  missing, the installer tells you and asks whether to add its dir to your
  env anyway (accept the default, type a custom path, or skip).
- **Records machine-specific values safely** — answers go to generated,
  gitignored local files (`~/.zshenv.local` for zsh,
  `~/.config/fish/conf.d/99-dotfiles-local.fish` for fish), never into
  tracked files. That includes the Android NDK version, which is picked as
  the newest installed `ndk/*` rather than pinned.
- **Offers tool installation** by delegating to `zsh/install.sh` (below) —
  package installs and plugin clones are not duplicated in the root script.

To restore a backup: delete the symlink, then copy the file back from
`~/.dotfiles-backup/<timestamp>/` (see `manifest.txt` there for the map).

## Setup (zsh + starship tools only)

1. Clone this repo and run the zsh installer (idempotent; safe to re-run):

   ```sh
   zsh/install.sh            # install tools/plugins and link zsh configs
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
