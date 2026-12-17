# Void Linux OS

This repository stores the configuration for a minimal Void Linux (glibc) system.
It uses `runit`, `Xorg`, `i3`, `Ghostty`, and `bash`.

## Structure

- `README.md`: System overview and dotfiles workflow.
- `GUIDE.md`: Step-by-step Void Linux installation and shortcut reference.
- `AGENTS.md`: Rules and system facts for AI agents.
- `bootstrap.sh`: Installs packages, enables services, and links configuration files.
- `packages/xbps.txt`: List of Void Linux packages to install.
- `runit/services.txt`: List of `runit` services to enable.
- `runit/custom/`: Custom `runit` service scripts.
- `system/`: System-level configuration files (such as TLP drop-ins).
- `config/`: Configuration files for `bash`, `dunst`, `ghostty`, `git`, `i3`, `i3status`, `nvim`, `tmux`, and `xinit`.
- `bin/`: Personal shell scripts (`os-reconcile`, `os-map`, `os-power-apply`), added to `PATH` by `.bashrc`.
- `web/`: Go static web app that renders the system dependency map (`os-map`).
- `private/`: Local folder for secrets, keys, and `rclone.conf`. Git ignores this folder.

## Setup on a Fresh Void Linux Install

1. Install `git` and `bash`:
   ```sh
   sudo xbps-install -Sy git bash
   ```
2. Clone this repository:
   ```sh
   git clone https://github.com/kdiffin/os.git ~/os
   ```
3. Run the setup script:
   ```sh
   cd ~/os && ./bootstrap.sh
   ```
4. Log out and log in again to apply group changes.
5. Start `i3`:
   ```sh
   startx
   ```

## Dotfiles Workflow

All configs in `~/os/config/` are symlinked to `~/.config/` or `~`. When you edit a linked file, you edit the repository file directly.

1. Run `./bootstrap.sh --links` only when you add a new config folder or home dotfile.
2. Check symlinks, package/service drift, and git changes:
   ```sh
   os-reconcile --status
   ```
3. Auto-fix links and commit changes (never commits `private/`):
   ```sh
   os-reconcile --sync
   ```
4. Run a continuous reconciliation loop (every 5 minutes):
   ```sh
   os-reconcile --watch 300
   ```
5. Open the interactive dependency map web app on `http://127.0.0.1:8080`:
   ```sh
   os-map
   ```

## Terminal and Shell Defaults

- **Ghostty** (`config/ghostty/config`): Minimal gray-and-white Void theme (`#242424` / `#e6e6e6`), no titlebar, no tabs.
- **Bash** (`config/bash/.bashrc`): Minimal Void prompt with trimmed path, git branch, dirty flag (`*`), and exit status color on `›`.
- **Shell tools**:
  - `Ctrl+R`: Fuzzy command history search (`fzf`).
  - `Ctrl+T`: Fuzzy file search (`fzf` + `fd`).
  - `Alt+C`: Fuzzy directory jump (`fzf`).
  - `z <dir>` / `zi`: Smart directory jump (`zoxide`).
  - `rg <pattern>`: Fast text search (`ripgrep`).

## Private Files

Do not commit files in `private/`.
Sync `private/` to Google Drive with `rclone`:

```sh
rclone sync ~/os/private gdrive:os-private
```

Restore `private/` on a new machine:

```sh
rclone copy gdrive:os-private ~/os/private
```
