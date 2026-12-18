# Agent Guide

Read this file before you change the system.

## Table of Contents

- [System Facts](#system-facts)
- [Dotfiles Layout](#dotfiles-layout)
- [Rules](#rules)

## System Facts

- Operating system: Void Linux (glibc).
- Shell: `bash`.
- Window manager: `sway` on Wayland with a `#242424` gray Void Linux wallpaper (`config/wallpaper/void-gray.png`). Fallback `i3`/Xorg configs stay in `config/i3` and `config/xinit`.
- Terminal: `ghostty` with `tmux`.
- Editors: `neovim` and GUI Doom `emacs` (`emacs-pgtk`).
- Audio: `pipewire` with `wireplumber` and `alsa-pipewire`.
- Bluetooth: `bluez` (`bluetoothd` runit service).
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
- Store personal Bash scripts in `scripts/<name>.sh`. Keep `bin/` clean with relative symlinks only for top-level entrypoints (`bin/os`, `bin/obsidian`, `bin/os-sway-session`). `config/bash/.bashrc` adds `~/os/bin` to `PATH`.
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
