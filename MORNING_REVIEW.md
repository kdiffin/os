# Morning Review Guide

Use this guide to review the overnight Void Linux setup, check your backups, and push `~/os` to GitHub.

## 1. Summary of Tonight's Migration

- **Base OS & Packages**: Void Linux (glibc) with `runit`. `packages/xbps.txt` tracks 101 packages and `runit/services.txt` tracks 12 enabled services.
- **Boot Login (`greetd` + `tuigreet`)**: Minimal TUI greeter on VT7 starts `startx` after login. TTY1 to TTY6 stay available as rescue consoles.
- **Xorg & `i3` Desktop**: Minimal X11 session with `i3`, `dmenu`, `i3status`, `dunst`, `maim` + `xclip` screenshots, `pamixer` / `brightnessctl` keys, and Void wallpapers (`feh`).
- **Touchpad**: Xorg `libinput` drop-in (`/etc/X11/xorg.conf.d/30-touchpad.conf`) enables tap-to-click with `lrm` button mapping.
- **Power, Thermal & Memory**: `tlp` (`99-void-minimal.conf`), `thermald`, `zramen` compressed swap, and X11 DPMS timers (`xset`).
- **Live Theme Switcher (`os-theme`)**: Switches between Void dark (`#242424`) and Plan 9 light (`#efefea`) across Ghostty, `i3`, `i3status`, `dunst`, `tmux`, Neovim, and `bash`.
- **Lockscreen (`os-lock`)**: Theme-aware `i3lock` wrapper using dedicated Void dark (`lock-dark.png`) and Plan 9 light (`lock-light.png`) images.
- **Terminal & Shell**: `ghostty`, `tmux` (`screen-256color`, transparent top bar, vim pane navigation, `fzf` session switcher), and `bash` (Void prompt, `stty -ixon` for `Ctrl+S`, `fzf`/`fd`/`rg`/`bat`/`zoxide`/`eza`).
- **Stock Neovim 0.13 + Native LSP**: Zero-plugin `init.lua` and `lua/lsp.lua` with floating `fzf`/`rg` pickers, persistent floating terminal, `Ctrl+S` save, Void dark/light colorschemes, and native `vim.lsp.config` for `gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, and `lua-language-server`.
- **Dotfiles & System Map**: `bootstrap.sh --links`, `os-reconcile`, and the Go `os-map` web app (`~/os/web/`).

## 2. How to Review Every Diff Yourself

Run `lg` (`lazygit`) inside `~/os` to browse all commits interactively, or run these `git` commands by topic.

### Full Overview

```sh
git -C ~/os log origin/main..HEAD --oneline
git -C ~/os diff --stat origin/main..HEAD
```

### Ghostty

```sh
git -C ~/os diff origin/main..HEAD -- config/ghostty/
```

### Bash

```sh
git -C ~/os diff origin/main..HEAD -- config/bash/
```

### Tmux

```sh
git -C ~/os diff origin/main..HEAD -- config/tmux/
```

### i3, i3status, Dunst & Xinit

```sh
git -C ~/os diff origin/main..HEAD -- config/i3/ config/i3status/ config/dunst/ config/xinit/
```

### Stock Neovim 0.13 & Native LSP

```sh
git -C ~/os diff origin/main..HEAD -- config/nvim/ packages/xbps.txt
```

### Plan 9 Light / Void Dark (`os-theme`)

```sh
git -C ~/os log -p -n 2 -- bin/os-theme config/theme/
```

### Lockscreen (`os-lock`)

```sh
git -C ~/os diff origin/main..HEAD -- bin/os-lock
```

### Power, Battery, Thermal & ZRAM (`tlp` / `thermald` / `zramen`)

```sh
git -C ~/os diff origin/main..HEAD -- system/tlp/ bin/os-power-apply runit/services.txt
```

### Touchpad (`libinput`)

```sh
git -C ~/os show 7add068
```

### Boot Login (`greetd` + `tuigreet`)

```sh
git -C ~/os diff origin/main..HEAD -- system/greetd/ bin/os-login-apply
```

### Reconciliation & Go `os-map`

```sh
git -C ~/os diff origin/main..HEAD -- bin/os-reconcile bin/os-map web/
```

## 3. Where Every Config Lives (Edit & Reload Map)

| Component | Repo File | Live Path | How to Apply / Test After Editing |
| --- | --- | --- | --- |
| Ghostty | `~/os/config/ghostty/config` (`theme-*.conf`) | `~/.config/ghostty/config` | Press `Ctrl+Shift+,` in Ghostty |
| Bash | `~/os/config/bash/.bashrc` | `~/.bashrc` | Run `source ~/.bashrc` |
| Tmux | `~/os/config/tmux/tmux.conf` (`theme-*.conf`) | `~/.config/tmux/tmux.conf` | Press `prefix+r` or run `tmux source-file ~/.config/tmux/tmux.conf` |
| i3 | `~/os/config/i3/config` (`theme-*.conf`) | `~/.config/i3/config` | Press `Super+Shift+r` or run `i3-msg restart` |
| i3status | `~/os/config/i3status/config` (`config-*`) | `~/.config/i3status/config` | Press `Super+Shift+r` (`i3-msg restart`) |
| Dunst | `~/os/config/dunst/dunstrc` (`dunstrc-*`) | `~/.config/dunst/dunstrc` | Run `pkill dunst; dunst &` then `notify-send "Test" "OK"` |
| Neovim & LSP | `~/os/config/nvim/init.lua`, `lua/lsp.lua`, `colors/` | `~/.config/nvim/` | Reopen `nvim` and run `:checkhealth vim.lsp` |
| Theme switcher | `~/os/bin/os-theme`, `~/os/config/theme/current` | `~/.config/theme/current` | Run `os-theme toggle` or `os-theme status` |
| Lockscreen | `~/os/bin/os-lock`, `~/os/config/wallpaper/lock-*.png` | `~/.config/wallpaper/` | Press `Super+Shift+x` or run `os-lock` |
| X11 session | `~/os/config/xinit/.xinitrc` | `~/.xinitrc` | Log out and back in, or check `xset q` |
| Git | `~/os/config/git/config` | `~/.config/git/config` | Run `git config --list --show-origin` |
| Power (TLP) | `~/os/system/tlp/99-void-minimal.conf` | `/etc/tlp.d/99-void-minimal.conf` | Run `os-power-apply` or `sudo tlp start && sudo tlp-stat -s` |
| Touchpad | `~/os/system/xorg/30-touchpad.conf` | `/etc/X11/xorg.conf.d/30-touchpad.conf` | Copy with `sudo install -Dm644 ...` and restart Xorg |
| Boot login | `~/os/system/greetd/config.toml` | `/etc/greetd/config.toml` | Run `os-login-apply` (takes effect on VT7 / next reboot) |
| Packages | `~/os/packages/xbps.txt` | Void `xbps` database | Run `./bootstrap.sh` or `sudo xbps-install -S <pkg>` |
| Services | `~/os/runit/services.txt` | `/var/service/<name>` | Run `./bootstrap.sh` and `sudo sv status /var/service/*` |
| System map | `~/os/web/` (`main.go`, `static/*`) | `~/os/bin/os-map` | Run `os-map` and open `http://127.0.0.1:8080` |

## 4. Backup & Git Status Check

Safe metadata check from the overnight run:

- **`rclone` process**: Not running.
- **`~/Work`**: Present (4 top-level items).
- **`~/personal`**: Not restored yet (directory is missing). Restore it when ready:
  ```sh
  rclone copy gdrive:pc-backup-2026-12-16/personal ~/personal
  ```
- **`~/os/private`**: Present (1 top-level item). Restore remaining private files from Google Drive if needed:
  ```sh
  rclone copy gdrive:os-private ~/os/private
  ```
  Never commit files from `~/os/private/`.
- **GitHub CLI (`gh`) & Push**: `gh auth status` reports that you are not logged into GitHub yet. Local `main` is ahead of `origin/main` (`https://github.com/kdiffin/os`). Authenticate and push:
  ```sh
  gh auth login
  git -C ~/os push origin main
  ```

## 5. Morning 2-Minute Verification Checklist

1. **Test live theme switching**:
   ```sh
   os-theme toggle
   os-theme status
   os-theme toggle
   ```
   Verify that Ghostty, `i3`, `i3status`, `dunst`, `tmux`, Neovim, and `bash` switch cleanly between Plan 9 light and Void dark.
2. **Check battery draw on battery power**:
   Unplug the AC adapter, wait 15 seconds, and run:
   ```sh
   cat /sys/class/power_supply/BAT0/power_now
   sudo tlp-stat -b
   ```
   (Divide `power_now` by `1000000` for Watts.)
3. **Verify stock Neovim 0.13 + native LSP**:
   Open a `.go`, `.py`, or `.yaml` file in `nvim` and test:
   - `gd` (go to definition) and `K` (hover docs)
   - `Space Space` (fuzzy find files with `fd` + `fzf`)
   - `Space /` (live grep with `rg` + `fzf`)
   - `Ctrl+/` (toggle persistent floating terminal)
   - `Ctrl+s` (save buffer)
4. **Check dotfiles state and system map**:
   ```sh
   os-reconcile --status
   os-map
   ```
   Open `http://127.0.0.1:8080` to verify packages, services, symlinks, and `/etc/` configs.
5. **Push `~/os` to GitHub**:
   ```sh
   gh auth login
   git -C ~/os push origin main
   ```
