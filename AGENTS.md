# Agent Guide

Read this file before you change the system.

## System Facts

- Operating system: Void Linux (glibc).
- Shell: `bash`.
- Window manager: `i3` on `Xorg` with a `#2e2e2e` gray Void Linux wallpaper (`config/wallpaper/void-gray.png`).
- Terminal: `ghostty` with `tmux`.
- Editor: `neovim`.
- Package manager: `xbps`.
  - Update system: `sudo xbps-install -Su`
  - Install package: `sudo xbps-install -S <name>`
  - Search package: `xbps-query -Rs <name>`
  - Remove package: `sudo xbps-remove -R <name>`
- Init system: `runit`.
  - Available services: `/etc/sv/<name>`
  - Enabled services: `/var/service/<name>`
  - Enable service: `sudo ln -s /etc/sv/<name> /var/service/`
  - Check status: `sudo sv status /var/service/*`
  - Restart service: `sudo sv restart <name>`

## Dotfiles Layout

- Store XDG configs in `config/<app>/`. `bootstrap.sh` links each folder to `~/.config/<app>`.
- Store home dotfiles in `config/bash/` and `config/xinit/`. `bootstrap.sh` links them to `~`.
- Store personal scripts in `bin/`. `config/bash/.bashrc` adds `~/os/bin` to `PATH`.
- Run `./bootstrap.sh --links` to refresh symlinks without reinstalling packages.

## Rules

1. Do not commit any file from `private/`.
2. Do not put keys, tokens, or passwords in tracked files.
3. Keep the system minimal. Use CLI tools first.
4. Always store permanent dotfiles in `config/` and link them via `bootstrap.sh`. Do not leave untracked edits only in `~` or `~/.config/`.
5. Add every permanent package to `packages/xbps.txt`.
6. Add every permanent `runit` service to `runit/services.txt`.
7. Commit dotfile, package, and service changes to this repository.
8. Write all documentation in simple, direct English (ASD-STE100 style).
