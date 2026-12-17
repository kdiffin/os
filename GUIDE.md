# Void Linux Install Guide

Use this guide on your phone while you install Void Linux.

## 1. Disk Partitions (`/dev/nvme0n1`)

Do not run `cfdisk`. Keep the current partition table.

- `/dev/nvme0n1p1` (2 GB, `vfat`): Shared EFI. Mount at `/boot/efi`. **Do NOT format.**
- `/dev/nvme0n1p2` (136.5 GB, `crypto_LUKS`): Old Omarchy install. **Format** as `ext4` (or `btrfs`) and mount at `/`.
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

## 3. First Boot Setup

Log in as `kdiffin`.

1. Update and install `git` and `bash`:
   ```sh
   sudo xbps-install -Syu
   sudo xbps-install -Sy git bash
   ```
2. Clone your OS repo:
   ```sh
   git clone https://github.com/kdiffin/os.git ~/os
   ```
3. Run the bootstrap script:
   ```sh
   cd ~/os && ./bootstrap.sh
   ```
4. Log out and log in again (applies `docker`, `video`, `audio`, `input` groups).
5. Connect to Wi-Fi (if needed):
   ```sh
   nmtui
   ```
6. Start `i3`:
   ```sh
   startx
   ```

## 4. Restore Private Files & Backup

1. Configure `rclone` or copy `rclone.conf` from Google Drive (`os-private/rclone.conf`) to `~/os/private/rclone.conf`, then link it:
   ```sh
   mkdir -p ~/.config/rclone
   ln -sfn ~/os/private/rclone.conf ~/.config/rclone/rclone.conf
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

## 5. `i3` Keybindings

- `Super + Enter`: Open Ghostty terminal
- `Super + d`: Open `dmenu` launcher
- `Super + Shift + q`: Close window
- `Super + Shift + s` / `Print`: Screenshot selection / full screen to clipboard
- `Super + Shift + x`: Lock screen (`os-lock` / `i3lock`)
- `Super + h/j/k/l`: Move focus
- `Super + Shift + h/j/k/l`: Move window
- `Super + b` / `Super + v`: Split next window side by side / stacked
- `Super + e`: Toggle split direction
- `Super + 1..9`: Switch workspace
- `Super + Shift + r`: Restart `i3` (reload bar/config)
- `Super + Shift + e`: Exit `i3`
- Media / brightness keys: Volume (`pamixer`) and backlight (`brightnessctl`)
- Run Obsidian: `flatpak run md.obsidian.Obsidian`

## 6. Shell & Tools (`bash`)

- `Ctrl + r`: Fuzzy history search (`fzf`)
- `Ctrl + t`: Fuzzy file search with `bat` preview (`fzf` + `fd`)
- `Alt + c`: Fuzzy directory jump (`fzf`)
- `ff` / `frg <text>`: Fuzzy find file or code (`rg`) and open in `nvim`
- `ll` / `lt` / `catp` / `lg`: `eza` list, `eza` tree, `bat`, `lazygit`
- `z <name>` / `zi`: Smart directory jump (`zoxide`)
- `os-reconcile --status` / `--sync` / `--watch`: Verify and sync dotfiles
- `os-theme toggle` / `dark` / `light` / `status`: Switch Void dark and Plan 9 light themes live
- `os-lock`: Lock screen with theme-aware Void lockscreen image
- `os-power-apply`: Apply `tlp`, `thermald`, and `zramen` power config (`system/tlp/99-void-minimal.conf`)
- `os-login-apply`: Enable `greetd` + `tuigreet` boot login on VT7 (`system/greetd/config.toml`)
- `os-map`: Start the Go system dependency map on `http://127.0.0.1:8080`

## 7. Stock Neovim 0.13 & Native LSP

Zero-plugin config (`config/nvim/init.lua` and `config/nvim/lua/lsp.lua`) using `xbps` LSP servers (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`):

- `Space Space`: Fuzzy find files (`fd` + `fzf` + `bat`)
- `Space /`: Live grep (`rg` + `fzf` + `bat`)
- `Ctrl + /`: Toggle persistent floating terminal
- `Ctrl + s`: Save buffer
- `gd` / `gr` / `K`: Go to definition, references, hover docs
- `Space ca` / `Space cr` / `Space cf`: Code action, rename, format (`gopls` formats Go on save)

See `MORNING_REVIEW.md` for the full config map and verification checklist.
