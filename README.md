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
- `config/`: Configuration files for `bash`, `i3`, `ghostty`, `tmux`, `nvim`, `git`, and `xinit`.
- `bin/`: Personal shell scripts (added to `PATH` by `.bashrc`).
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

Save all permanent configuration changes in this repository:

1. Put `~/.config/<app>` configs in `~/os/config/<app>/`.
2. Put home dotfiles (like `.bashrc`, `.bash_profile`, `.xinitrc`) in `~/os/config/<group>/` and add their symlink to `bootstrap.sh`.
3. Run the link-only mode after adding a new dotfile:
   ```sh
   cd ~/os && ./bootstrap.sh --links
   ```
4. Commit and push your changes:
   ```sh
   cd ~/os
   git add -A
   git commit -m "Describe the change"
   git push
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
