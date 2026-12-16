# OS & Agent Context (Void Linux)

This repo is the single source of truth for this machine: a minimalistic, CLI-first, agent-first **Void Linux (glibc)** setup running **runit**, **Xorg + i3**, and **Ghostty**.

## System Architecture
- **Distro:** Void Linux (glibc)
- **Package Manager:** `xbps-install -Su`, `xbps-install -S <pkg>`, `xbps-query -Rs <pkg>`, `xbps-remove -R <pkg>`
- **Init / Services:** `runit`
  - Available services: `/etc/sv/<name>`
  - Enabled services: symlinks in `/var/service/<name>`
  - Commands: `sudo sv status /var/service/*`, `sudo sv up|down|restart <name>`
- **Window Manager:** `i3` (Xorg, started via `startx` / `~/.xinitrc`, solid gray `#2e2e2e` background)
- **Terminal:** `ghostty` + `tmux`
- **Editor:** `neovim`

## Repo Layout
- `packages/xbps.txt` — declarative Void packages installed by `bootstrap.sh`
- `runit/services.txt` — system services symlinked into `/var/service/`
- `runit/custom/` — custom runit service scripts
- `config/` — dotfiles symlinked into `~/.config/` (via `bootstrap.sh`)
- `bin/` — personal CLI scripts (on `$PATH`)
- `private/` — **gitignored** local-only directory containing keys, tokens, `rclone.conf`, and private notes. Backed up separately via `rclone sync ~/os/private gdrive:os-private`.

## Rules for Agents
1. **Never** commit anything inside `private/` or hardcode secrets in tracked files.
2. Keep the system minimal: prefer CLI tools, avoid heavy daemons or unnecessary GUI apps.
3. Whenever you install a persistent package or enable a `runit` service, record it in `packages/xbps.txt` or `runit/services.txt`.
