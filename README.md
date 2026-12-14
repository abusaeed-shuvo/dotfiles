# Dotfiles & Shell Styles

This repository contains my personal **shell design**, **prompt configuration**, and other **UI / terminal styles** that I use across my systems.

I keep these files here so I can easily sync my setup between devices.

## Usage

Feel free to:
- Use anything you like
- Copy or adapt the configs
- Learn from them for your own setup

No guarantees, no strict structure — just styles I enjoy using.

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

`~/.zshrc.local` (gitignored) is sourced at the end of `zsh/.zshrc` for
machine-specific tweaks that should not be committed.

## License

Public use is welcome.  
If something here helps you, that’s awesome 
