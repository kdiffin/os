# Agent Guide

Read this file before you change the system.

## System Facts

- Operating system: Void Linux (glibc).
- Shell: `bash`.
- Window manager: `i3` on `Xorg` with a solid gray (`#2e2e2e`) background.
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

## Rules

1. Do not commit any file from `private/`.
2. Do not put keys, tokens, or passwords in tracked files.
3. Keep the system minimal. Use CLI tools first.
4. Add every permanent package to `packages/xbps.txt`.
5. Add every permanent `runit` service to `runit/services.txt`.
6. Write all documentation in simple, direct English (ASD-STE100 style).
