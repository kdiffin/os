# Void Linux OS

This repository stores the configuration for a minimal Void Linux (glibc) system.
It uses `runit`, `Xorg`, `i3`, `Ghostty`, and `bash`.

## Structure

- `README.md`: System overview and dotfiles workflow.
- `GUIDE.md`: Step-by-step Void Linux installation and shortcut reference.
- `MORNING_REVIEW.md`: Overnight migration summary, diff commands, config map, and checklist.
- `AGENTS.md`: Rules and system facts for AI agents.
- `bootstrap.sh`: Installs packages, copies `system/` configs to `/etc/`, enables services, and links configuration files.
- `packages/xbps.txt`: List of Void Linux packages and LSP servers to install.
- `runit/services.txt`: List of `runit` services to enable (`dbus`, `elogind`, `NetworkManager`, `chronyd`, `socklog-unix`, `nanoklogd`, `sshd`, `docker`, `tlp`, `thermald`, `zramen`, `greetd`).
- `runit/custom/`: Custom `runit` service scripts.
- `system/`: System-level `/etc/` configuration files:
  - `system/tlp/99-void-minimal.conf` -> `/etc/tlp.d/99-void-minimal.conf` (power profile)
  - `system/greetd/config.toml` -> `/etc/greetd/config.toml` (VT7 `tuigreet` login -> `startx`)
  - `system/xorg/30-touchpad.conf` -> `/etc/X11/xorg.conf.d/30-touchpad.conf` (`libinput` tap-to-click)
- `config/`: Configuration files for `bash`, `dunst`, `ghostty`, `git`, `i3`, `i3status`, `nvim`, `theme`, `tmux`, `wallpaper`, and `xinit`.
- `bin/`: Personal shell scripts, added to `PATH` by `.bashrc`:
  - `os-lock`: Theme-aware `i3lock` screen lock with Void dark/light images.
  - `os-login-apply`: Installs and enables `greetd` + `tuigreet` boot login on VT7.
  - `os-map`: Launches the Go system dependency map web app on `http://127.0.0.1:8080`.
  - `os-power-apply`: Installs and activates `tlp`, `thermald`, and `zramen`.
  - `os-reconcile`: Checks symlinks, detects drift, and commits dotfiles safely.
  - `os-theme`: Switches Void dark and Plan 9 light themes live across the desktop and shell.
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

## Terminal, Editor, and Shell Defaults

- **Ghostty** (`config/ghostty/config`): Minimal Void dark (`#242424`) and Plan 9 light (`#efefea`) themes switched via `os-theme`, no titlebar, no tabs.
- **Bash** (`config/bash/.bashrc`): Minimal Void prompt with trimmed path, git branch, dirty flag (`*`), exit status color on `›`, and `stty -ixon` so `Ctrl+S` works in `nvim`.
- **Neovim 0.13** (`config/nvim/init.lua`, `config/nvim/lua/lsp.lua`): Stock zero-plugin setup with floating `fzf`/`rg` pickers (`Space Space`, `Space /`), floating terminal (`Ctrl+/`), `Ctrl+s` save, and native LSP (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`).
- **Theme Switcher** (`bin/os-theme`): Run `os-theme toggle` to switch Void dark and Plan 9 light live across Ghostty, `i3`, `i3status`, `dunst`, `tmux`, Neovim, and `bash`.
- **Shell tools**:
  - `Ctrl+R`: Fuzzy command history search (`fzf`).
  - `Ctrl+T`: Fuzzy file search (`fzf` + `fd`).
  - `Alt+C`: Fuzzy directory jump (`fzf`).
  - `z <dir>` / `zi`: Smart directory jump (`zoxide`).
  - `rg <pattern>`: Fast text search (`ripgrep`).

See `MORNING_REVIEW.md` for the full edit-and-reload map and verification checklist.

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
