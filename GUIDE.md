# Void Linux Install Guide

Use this guide on your phone while you install Void Linux.

## Table of Contents

- [1. Disk Partitions (`/dev/nvme0n1`)](#1-disk-partitions-devnvme0n1)
- [2. Void Installer Steps](#2-void-installer-steps)
- [3. First Boot Setup (Full Reproducibility)](#3-first-boot-setup-full-reproducibility)
- [4. Restore Private Files and Backup](#4-restore-private-files-and-backup)
- [5. Sway (Wayland) Keybindings](#5-sway-wayland-keybindings)
- [6. Audio (`PipeWire`) and Bluetooth (`bluez`)](#6-audio-pipewire-and-bluetooth-bluez)
- [7. Shell and Tools (`bash`)](#7-shell-and-tools-bash)
- [8. Stock Neovim 0.13 and Native LSP](#8-stock-neovim-013-and-native-lsp)
- [9. Doom Emacs Quick Start (`emacs-pgtk`)](#9-doom-emacs-quick-start-emacs-pgtk)

## 1. Disk Partitions (`/dev/nvme0n1`)

Do not run `cfdisk`. Keep the current partition table.

- `/dev/nvme0n1p1` (2 GB, `vfat`): Shared EFI. Mount at `/boot/efi`. **Do NOT format.**
- `/dev/nvme0n1p2` (136.5 GB, `crypto_LUKS`): Linux root. **Format** as `ext4` (or `btrfs`) and mount at `/`.
- `/dev/nvme0n1p3` (16 MB): Windows MSR. **Do not touch.**
- `/dev/nvme0n1p4` (100 GB, `ntfs`): Windows. **Do not touch.**

## 2. Void Installer Steps

1. Boot the Void Linux **glibc** ISO.
2. Log in as `root` (password: `voidlinux`).
3. Run `void-installer`.
4. Set Keyboard, Network, Source (Network), Hostname, Locale, Timezone, Root password, and User account (`kdiffin`, add to `wheel` group).
5. **Bootloader:** Install GRUB to `/dev/nvme0n1`.
6. **Partition:** Skip this step.
7. **Filesystems:**
   - `/dev/nvme0n1p1` -> `vfat`, mount `/boot/efi`, Create filesystem: **No**.
   - `/dev/nvme0n1p2` -> `ext4`, mount `/`, Create filesystem: **Yes**.
8. **Install** and reboot.

## 3. First Boot Setup (Full Reproducibility)

Log in as `kdiffin`.

1. Update and install `git` and `bash`:
   ```sh
   sudo xbps-install -Syu
   sudo xbps-install -Sy git bash
   ```
2. Clone the OS repo and run the single bootstrap script:
   ```sh
   git clone https://github.com/kdiffin/os.git ~/os
   cd ~/os && ./bootstrap.sh
   ```
   `bootstrap.sh` installs all packages, configures PipeWire + ALSA, copies `/etc/` configs (`greetd`, `tlp`, Xorg touchpad), enables all `runit` services (including `greetd` and `bluetoothd`), installs Flatpak Obsidian and `uv` `rembg`, links dotfiles, clones and builds Doom Emacs, and adds your user to `docker`, `video`, `audio`, and `input`.
3. Reboot:
   ```sh
   sudo reboot
   ```
4. At the VT7 `tuigreet` prompt, enter your password. `greetd` runs `os-sway-session` (`dbus-run-session sway`) automatically.
   - TTY1 to TTY6 stay available as rescue consoles (`Ctrl+Alt+F1..F6`).
   - Connect to Wi-Fi (if needed) with `nmtui`.
   - If you ever need Xorg + `i3` fallback from a TTY, run `startx`.

## 4. Restore Private Files and Backup

1. Copy `rclone.conf` from Google Drive (`os-private/rclone.conf`) to `~/os/private/rclone.conf`, then link it:
   ```sh
   ./bootstrap.sh --links
   ```
2. Restore your private folder:
   ```sh
   rclone copy gdrive:os-private ~/os/private
   ```
3. Restore any files you need from your backup:
   ```sh
   rclone ls gdrive:pc-backup-2026-12-16
   rclone copy gdrive:pc-backup-2026-12-16/Work ~/Work
   rclone copy gdrive:pc-backup-2026-12-16/personal ~/personal
   ```

## 5. Sway (Wayland) Keybindings

- `Super + Enter`: Open Ghostty terminal
- `Super + d`: Open `wmenu-run` launcher
- `Ctrl + Shift + b`: Open Chromium (native Wayland)
- `Super + Shift + q`: Close window
- `Super + Shift + s` / `Print`: Copy selected area / full screen to clipboard (`grim` + `slurp` + `wl-copy`)
- `Super + Shift + n`: Toggle `gammastep` night light (`4000K`)
- `Super + Shift + x`: Lock screen (`os lock` -> `swaylock`)
- `Super + h/j/k/l`: Move focus
- `Super + Shift + h/j/k/l`: Move window
- `Super + b` / `Super + v`: Split next window side by side / stacked
- `Super + e`: Toggle split direction
- `Super + 1..9`: Switch workspace
- `Super + Shift + 1..9`: Move window to workspace
- `Super + Shift + r` or `Super + Shift + c`: Reload Sway config and status bar
- `Super + Shift + e`: Exit Sway
- Media / brightness keys: Volume (`pamixer`) and backlight (`brightnessctl`)
- Run Obsidian (Wayland native): `obsidian`

## 6. Audio (`PipeWire`) and Bluetooth (`bluez`)

- **Audio**: `pipewire` starts with Sway and spawns `wireplumber` and `pipewire-pulse`. ALSA routes through PipeWire automatically.
  - Check volume: `pamixer --get-volume-human`
  - Inspect nodes: `wpctl status`
- **Bluetooth**: `bluetoothd` runs as a `runit` service. Use `os bt` to manage Bluetooth from the CLI:
  ```sh
  os bt                # show service, rfkill, power, and connected devices
  os bt on             # unblock rfkill and power on controller
  os bt scan           # scan for 10s and list devices
  os bt connect <MAC>  # connect to a paired device
  os bt off            # power off and block rfkill
  os bt ctl            # open interactive bluetoothctl for first-time pairing
  ```

## 7. Shell and Tools (`bash`)

- `Ctrl + r`: Fuzzy history search (`fzf`)
- `Ctrl + t`: Fuzzy file search with `bat` preview (`fzf` + `fd`)
- `Alt + c`: Fuzzy directory jump (`fzf`)
- `ff` / `frg <text>`: Fuzzy find file or code (`rg`) and open in `nvim`
- `ll` / `lt` / `catp` / `lg`: `eza` list, `eza` tree, `bat`, `lazygit`
- `z <name>` / `zi`: Smart directory jump (`zoxide`)
- `os help` / `os status`: Unified CLI help and live 1-screen system summary (scripts live in `scripts/*.sh`; `bin/` links only `os`, `obsidian`, and `os-sway-session`)
- `os fetch [args...]`: Show system information with `fastfetch`
- `os bt [on|off|status|scan|devices|connect|disconnect|ctl]`: Control Bluetooth and `rfkill`
- `os theme [toggle|dark|light|status]`: Switch Void dark and Plan 9 light themes live (including GTK 3/4 and `gsettings`)
- `os lock`: Lock screen with theme-aware Void lockscreen image
- `os reconcile [--status|--sync|--push|--watch]`: Check symlinks and warn on package/service drift; `--sync` repairs symlinks and commits `~/os` without editing `packages/xbps.txt` (see `os reconcile --help`)
- `os apply <sway|emacs|power|login|sys|links>`: Run an apply script or refresh dotfile symlinks
- `os map`: Start the Go system dependency map on `http://127.0.0.1:8080`

## 8. Stock Neovim 0.13 and Native LSP

Zero-plugin config (`config/nvim/init.lua` and `config/nvim/lua/lsp.lua`) using `xbps` LSP servers (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`):

- `Space Space`: Fuzzy find files (`fd` + `fzf` + `bat`)
- `Space /`: Live grep (`rg` + `fzf` + `bat`)
- `Ctrl + /`: Toggle persistent floating terminal
- `Ctrl + s`: Save buffer
- `Space y` / `Space p`: Copy / paste with system clipboard (`wl-copy` on Wayland, `xclip` on X11)
- `gd` / `gr` / `K`: Go to definition, references, hover docs
- `Space ca` / `Space cr` / `Space cf`: Code action, rename, format (`gopls` formats Go on save)

## 9. Doom Emacs Quick Start (`emacs-pgtk`)

Launch GUI Doom Emacs from `Super + d` (`emacs`) or run `emacs &`. It syncs Void dark and Plan 9 light themes live with `os theme`.

- `SPC .`: Find file
- `SPC /`: Search project (`ripgrep`)
- `SPC b b`: Switch buffer
- `SPC p p`: Switch project
- `SPC g g`: Open Magit
- `SPC o t` / `SPC o e`: Open `vterm` / `eshell`
- `SPC h r r`: Reload Doom config
- After editing `config/doom/init.el` or `packages.el`, run `~/.config/emacs/bin/doom sync` (or `os apply emacs`).

See `REVIEW.md` for the change summary, config edit/reload map, and verification checklist.
