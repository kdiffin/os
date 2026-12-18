# System Review Guide

Use this guide to review the Void Linux setup, inspect git history, edit configs, and check live system state.

## Table of Contents

- [1. Summary of Changes](#1-summary-of-changes)
- [2. Backup Restoration Summary](#2-backup-restoration-summary)
- [3. Neovim Performance and Scroll Tuning](#3-neovim-performance-and-scroll-tuning)
- [4. Review Git History Yourself](#4-review-git-history-yourself)
- [5. Where Every Config Lives (Edit and Reload Map)](#5-where-every-config-lives-edit-and-reload-map)
- [6. Quick Verification Checklist](#6-quick-verification-checklist)
- [7. Left for You (Manual Tasks)](#7-left-for-you-manual-tasks)
  - [Host Firewall (Recommended on Shared or Public Wi-Fi)](#host-firewall-recommended-on-shared-or-public-wi-fi)
- [8. Roadmap (Future Ideas)](#8-roadmap-future-ideas)
  - [Unified OS TUI (`os tui` / Settings)](#unified-os-tui-os-tui--settings)

## 1. Summary of Changes

- **Base OS & Reproducibility**: Void Linux (glibc) with `runit`. `packages/xbps.txt` tracks 144 packages and `runit/services.txt` tracks 13 services. One command (`./bootstrap.sh`) reproduces the full system on a fresh install: packages, PipeWire/ALSA, `/etc/` configs, `runit` services, Flatpak Obsidian, dotfile symlinks, Doom Emacs, and user groups.
- **Sway (Wayland) Desktop & Login**: `greetd` + `tuigreet` on VT7 starts `os-sway-session` (`dbus-run-session sway`). TTY1 to TTY6 stay available as rescue consoles. Includes `wmenu-run`, `swaylock` (`os lock`), `swayidle` auto-lock/DPMS, `grim` + `slurp` + `wl-copy` screenshots, `wl-clip-persist`, `gammastep` (`4000K`), `xdg-desktop-portal-wlr` + `xdg-desktop-portal-gtk`, `noto-fonts-emoji`, and Intel VA-API. Fallback `i3` and `Xorg` configs remain in `config/i3/` and `config/xinit/`.
- **Unified `os` CLI & Scripts Layout** (`scripts/*.sh`, `bin/`, `config/bash/.bashrc`): All modular Bash scripts live in `scripts/*.sh`. `bin/` contains only three relative symlinks (`os`, `obsidian`, `os-sway-session`). `os` dispatches `status`, `fetch` (`fastfetch`), `bt`, `theme`, `lock`, `map`, `reconcile`, and `apply <sway|emacs|power|login|sys|links>` directly to `scripts/*.sh` with bash tab completion.
- **Audio (`PipeWire` + `WirePlumber` + ALSA)**: Sway starts `pipewire`, which spawns `wireplumber` and `pipewire-pulse` via `/etc/pipewire/pipewire.conf.d/`. ALSA routes through PipeWire via `/etc/alsa/conf.d/`.
- **Bluetooth (`bluez` + `os bt`)**: `bluetoothd` runs under `runit`. Use `os bt` (`status`, `on`, `off`, `scan`, `devices`, `connect <mac>`, `disconnect [mac]`, `ctl`) to unblock/block `rfkill`, power the controller, and manage devices.
- **Zero-Lag Power Stack (`tlp` + `thermald` + `zramen`)**: `system/tlp/99-void-minimal.conf` keeps `CPU_BOOST_ON_BAT=1` and `balance_performance` on AC and battery so coding stays responsive on battery.
- **Theme Switcher & GTK 3/4 Sync** (`scripts/os-theme.sh`, `config/gtk-3.0/`, `config/gtk-4.0/`): `os theme toggle` switches Void dark (`#242424`) and Plan 9 light (`#efefea`) live across Sway, `i3`, `i3status`, Ghostty, `dunst`, `tmux`, Neovim, Doom Emacs, `bash`, GTK 3/4 `settings.ini`, and `gsettings` (`org.gnome.desktop.interface color-scheme`).
- **Doom Emacs (`emacs-pgtk`)** (`config/doom/`, `scripts/os-emacs-apply.sh`): Native Wayland GUI Emacs with Void dark/light themes synced by `os theme`, Eglot wired to Void LSP binaries, Org-babel, Magit, `vterm`, and clean `doom sync` handling in `bootstrap.sh` and `os apply emacs`.
- **Stock Neovim 0.13 + Native LSP** (`config/nvim/`): Zero-plugin config with floating `fzf`/`rg` pickers, persistent floating terminal, `Ctrl+s` save, Wayland/X11 async clipboard, lazy per-filetype native LSP (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`), and scroll micro-stutter fixes (`b74f5ce`: debounced `matchparen`, `showcmd = false`).
- **Systems & Distributed Stack** (`scripts/os-sys-apply.sh`): `docker`, `kubectl`, `k3d`, `kubernetes-helm`, `k9s`, `stern`, `kustomize`, `vegeta`, `hey`, `hyperfine`, `iperf3`, `fio`, `grpcurl`, `protobuf`, `buf`, `websocat`, `bpftrace`, `bpftool`, `perf`, `valgrind`, and `wireshark`.
- **Service & Repo Cleanup**: Disabled obsolete `touchegg` and empty `iptables`/`ip6tables` services (which caused a 1-second Docker firewall flush loop), and removed legacy X11 `config/touchegg/` and `bin/os-gestures-apply`.

## 2. Backup Restoration Summary

Personal and work directories were restored from Google Drive and verified with `rclone check --one-way` (**0 diffs**).

- Legacy `.config/` files from the previous OS were skipped so they do not overwrite Void dotfiles.
- `~/os/private/` remains git-ignored and keeps local secrets such as `rclone.conf`.

## 3. Neovim Performance and Scroll Tuning

Stock Neovim 0.13 was profiled in a real PTY and tuned for low latency:

| Benchmark / Fix | Result | Notes |
| --- | --- | --- |
| Empty startup | `14.1 ms` (`-41%`) | Down from `23.8 ms` (min `9.7 ms`) |
| Edit loop (`50× yy+dd+p+u`) | `48.7 ms` (`3.6×` faster) | Pure in-memory `dd`/`x`/`c`, debounced async clipboard on `y`, plus `Space y` / `Space p` |
| TUI scroll (`500× j`, 5k-line Go) | `49.7 ms` (`2.8×` faster) | Pure C statusline, `synmaxcol = 240`, `cursorline = false` |
| Scroll micro-stutter fix (`b74f5ce`) | Smooth hold-to-scroll | Debounced `matchparen` on cursor move and disabled `showcmd` |
| `<Esc>` to `InsertLeave` | `10.2 ms` (`4.9×` faster) | `ttimeoutlen = 10` |
| `gopls` attach | `43.0 ms` (`-43%`) | Lazy per-filetype native LSP enable |

## 4. Review Git History Yourself

Run `lg` (`lazygit`) inside `~/os` to browse commits interactively, or run:

```sh
git -C ~/os log -n 15 --oneline
git -C ~/os show --stat HEAD
git -C ~/os diff HEAD~3..HEAD --stat
git -C ~/os diff b74f5ce~1..b74f5ce
```

## 5. Where Every Config Lives (Edit and Reload Map)

| Component | Repo File | Live Path | How to Apply / Test |
| --- | --- | --- | --- |
| Unified CLI | `~/os/scripts/os.sh` | `~/os/bin/os` (in `PATH`) | Run `os help`, `os status`, `os fetch`, `os bt` |
| Sway (Wayland) | `~/os/config/sway/config` (`theme-*.conf`) | `~/.config/sway/config` | Press `Super+Shift+r` or run `swaymsg reload` |
| Sway session | `~/os/scripts/os-sway-session.sh` | `~/os/bin/os-sway-session` (invoked by `greetd`) | Takes effect on next login |
| Boot login | `~/os/system/greetd/config.toml` | `/etc/greetd/config.toml` | Run `os apply login` (takes effect on VT7 / reboot) |
| Ghostty | `~/os/config/ghostty/config` (`theme-*.conf`) | `~/.config/ghostty/config` | Press `Ctrl+Shift+,` or run `os theme` |
| Bash & completion | `~/os/config/bash/.bashrc` | `~/.bashrc` | Run `source ~/.bashrc` |
| Tmux | `~/os/config/tmux/tmux.conf` (`theme-*.conf`) | `~/.config/tmux/tmux.conf` | Press `prefix+r` or run `tmux source-file ~/.config/tmux/tmux.conf` |
| i3status | `~/os/config/i3status/config` (`config-*`) | `~/.config/i3status/config` | Press `Super+Shift+r` |
| Dunst | `~/os/config/dunst/dunstrc` (`dunstrc-*`) | `~/.config/dunst/dunstrc` | Run `dunstctl reload ~/.config/dunst/dunstrc` |
| GTK 3 / 4 | `~/os/config/gtk-3.0/settings.ini`, `gtk-4.0/settings.ini` | `~/.config/gtk-3.0/`, `~/.config/gtk-4.0/` | Updated by `os theme`; restart GTK apps if needed |
| Neovim & LSP | `~/os/config/nvim/init.lua`, `lua/lsp.lua`, `colors/` | `~/.config/nvim/` | Reopen `nvim` and run `:checkhealth vim.lsp` |
| Doom Emacs | `~/os/config/doom/` | `~/.config/doom/` | Run `SPC h r r` or `os apply emacs` |
| Theme switcher | `~/os/scripts/os-theme.sh`, `~/os/config/theme/current` | `~/.config/theme/current` | Run `os theme toggle` or `os theme status` |
| Lockscreen | `~/os/scripts/os-lock.sh`, `~/os/config/wallpaper/lock-*.png` | `~/.config/wallpaper/` | Press `Super+Shift+x` or run `os lock` |
| Power (TLP) | `~/os/system/tlp/99-void-minimal.conf` | `/etc/tlp.d/99-void-minimal.conf` | Run `os apply power` or `sudo tlp-stat -b` |
| PipeWire & ALSA | `bootstrap.sh` / `scripts/os-sway-apply.sh` | `/etc/pipewire/pipewire.conf.d/`, `/etc/alsa/conf.d/` | Run `wpctl status` and `pamixer --get-volume-human` |
| Bluetooth | `runit/services.txt`, `scripts/os.sh` | `/var/service/bluetoothd` | Run `os bt`, `os bt on`, `os bt off` |
| Git | `~/os/config/git/config` | `~/.config/git/config` | Run `git config --list --show-origin` |
| Xorg / i3 fallback | `~/os/config/i3/config`, `config/xinit/.xinitrc`, `system/xorg/30-touchpad.conf` | `~/.config/i3/`, `~/.xinitrc`, `/etc/X11/xorg.conf.d/` | Run `startx` from TTY1-TTY6 if needed |
| Packages & services | `~/os/packages/xbps.txt`, `~/os/runit/services.txt` | Void `xbps` + `/var/service/` | Run `./bootstrap.sh` or `os reconcile --status` |
| System map | `~/os/web/` (`main.go`, `static/*`), `~/os/scripts/os-map.sh` | `os map` | Run `os map` and open `http://127.0.0.1:8080` |

## 6. Quick Verification Checklist

1. **Inspect live system and dotfiles state**:
   ```sh
   os status
   os fetch
   ```
2. **Test Bluetooth CLI**:
   ```sh
   os bt
   os bt on
   os bt scan
   os bt off
   ```
3. **Test live theme switching (including GTK 3/4)**:
   ```sh
   os theme toggle
   os theme status
   os theme toggle
   ```
4. **Verify Neovim 0.13 + native LSP**:
   Open a `.go`, `.py`, or `.yaml` file in `nvim` and test `gd`, `K`, `Space Space`, `Space /`, `Ctrl+/`, and `Ctrl+s`.
5. **Open the live system dependency map**:
   ```sh
   os map
   ```
   Open `http://127.0.0.1:8080` to verify packages, services, symlinks, and `/etc/` configs.

## 7. Left for You (Manual Tasks)

### Host Firewall (Recommended on Shared or Public Wi-Fi)

Void currently has no active inbound host firewall (empty `iptables`/`ip6tables` services were disabled to stop the Docker flush loop). Adding a host firewall protects `sshd` (port 22), published `k3d`/Docker ports, and local dev servers when you connect to shared or public Wi-Fi.

Two clean options:

1. **Configure a default-deny inbound firewall (`nftables` or `ufw`)**:
   - Drop unsolicited inbound traffic on `wlp0s20f3`.
   - Allow loopback (`lo`), outbound traffic, established/related connections, and Docker/`k3d` bridge traffic (`docker0`, `br-*`).
   - Add the firewall package to `packages/xbps.txt` and its `runit` service to `runit/services.txt` so `./bootstrap.sh` reproduces it.
2. **Disable `sshd` if incoming SSH is not needed**:
   - Remove `/var/service/sshd` (`sudo rm /var/service/sshd`) and remove `sshd` from `runit/services.txt`.

## 8. Roadmap (Future Ideas)

### Unified OS TUI (`os tui` / Settings)

Build one terminal UI in Go with **Bubble Tea** to configure and inspect the whole OS from a single place. Follow Unix simplicity and *A Philosophy of Software Design* (deep, small modules; minimal state; delegate real work to existing CLI tools instead of reimplementing them):

- **Audio & display controls**: Adjust display brightness (`brightnessctl`), control volume/mute and switch audio outputs/mics (`wpctl` / `pactl`), toggle `gammastep` night light (`4000K`), and switch Void dark / Plan 9 light themes (`os theme toggle`).
- **Power & lab switchboard**: Show live battery wattage and TLP mode (`ac` / `bat` / IdeaPad conservation), start or stop the `k3d` `dev` cluster in one keypress to save battery, and inspect `runit` service status.
- **Connectivity shortcuts**: Toggle Bluetooth and connect paired devices (`os bt`), and jump into `nmtui` for Wi-Fi.
- **Monitors & tools**: Launch `btop` automatically for live system monitoring, plus one-key jumps to `k9s`, `lazygit`, `os fetch`, and `os reconcile --sync`.
- **Config & keybind browser**: List every tracked config (`sway`, `nvim`, `doom`, `ghostty`, `tmux`, `bash`, `tlp`, `greetd`) with its path and symlink status, open any file directly in `nvim`, and provide a searchable keybind cheat-sheet.

