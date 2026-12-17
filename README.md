# Void Linux OS

This repository stores the configuration for a minimal Void Linux (glibc) system.
It uses `runit`, `Xorg`, `i3`, `Ghostty`, and `bash`.

## Structure

- `README.md`: System overview and setup steps.
- `AGENTS.md`: Rules and system facts for AI agents.
- `bootstrap.sh`: Installs packages, enables services, and links configuration files.
- `packages/xbps.txt`: List of Void Linux packages to install.
- `runit/services.txt`: List of `runit` services to enable.
- `runit/custom/`: Custom `runit` service scripts.
- `config/`: Configuration files for `i3`, `ghostty`, `tmux`, `nvim`, `git`, and `xinit`.
- `bin/`: Personal shell scripts.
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
