# Void Linux OS

This repo stores my dotfiles and startup for my Void Linux setup. The motivation behind this repository/config is to:

- Show off my os config hehe.
- Not use Systemd (bloat (that's why we use Void Linux with `runit`).
- Be extremely performant, minimalistic and pleasent to use.
- Have an single source of truth for configuration (this repository, everything is symlinked on the OS itself)
    - This allows agents to iterate extremely fast on configuration and change / test things as needed.
- Eliminate configuration drift (`symlinks from repo and os reconcile`)
- Be an agent-first way of configuring your operating system. (As mentioned previously)
- Have an easy CLI tool to configure everything with one command: see `bin/os` - (features fetch, bluetooth integration, etc.)
- Have a cohesive developer environment for my backend/systems/distributed systems endeavours (comes preinstalled with stuff like sshd, nmap, k8s, k3d, blah blah)

I use `Neovim` as my text editor, `Sway` as my window manager, `tmux` as my terminal multiplexer, and some [other cool stuff](./config/). You can see the config for them all under this repository.

![Void Linux Sway Desktop](assets/desktop.png)

`os map` and the `os` command

<img width="446" height="442" align="right" alt="image" src="https://github.com/user-attachments/assets/245faf27-c219-4081-af44-81058cb9e129" />

the `os` command is a CLI tool used to manage bluetooth, config reconcilliation (`os reconcile`), fastfetch, theme (light dark etc), and core utils installation w/ configs (nvim, tmux sway etc.)

`os map` shows a map of all of important system utilities and packages installed on this machine. It's a nodep web server written in go that reads `xbps.txt` and other folders in this repo.
<img width="1406" height="702"  alt="image" src="https://github.com/user-attachments/assets/9950784f-f219-47b9-9fae-5b6b1a63b7c4" />
<img width="1406" height="760" alt="image" src="https://github.com/user-attachments/assets/8866a2f7-6f2f-4ca3-a851-1ccd3de3d46a" />



> [!NOTE] 
> **AI DISCLOSURE:** The rest of this README and repository is mainly AI generated.
> This repository is meant to be agent first and a way to boot void linux using a harness. I have successfully dialed my setup doing so.

## Table of Contents

- [Structure](#structure)
- [Setup on a Fresh Void Linux Install](#setup-on-a-fresh-void-linux-install)
- [Sway Keybindings](#sway-keybindings)
- [Desktop, Audio, Bluetooth, and Power](#desktop-audio-bluetooth-and-power)
- [Terminal, Editors, and Shell Defaults](#terminal-editors-and-shell-defaults)
- [Dotfiles Workflow](#dotfiles-workflow)
- [Private Files](#private-files)

## Structure

- `README.md`: System overview, keybindings, and dotfiles workflow.
- `GUIDE.md`: Step-by-step Void Linux installation and usage reference.
- `REVIEW.md`: System change summary, config edit/reload map, and verification checklist.
- `ROADMAP.md`: Open manual tasks and future plans.
- `AGENTS.md`: Rules and system facts for AI agents.
- `bootstrap.sh`: Installs packages, copies `system/` configs to `/etc/`, configures PipeWire and ALSA, enables `runit` services, installs Flatpak Obsidian, links dotfiles, and sets up Doom Emacs.
- `packages/xbps.txt`: List of Void Linux packages, Wayland/Sway tools, audio/Bluetooth, VA-API, portals, emoji fonts, and LSP servers.
- `runit/services.txt`: List of `runit` services to enable (`dbus`, `elogind`, `NetworkManager`, `chronyd`, `socklog-unix`, `nanoklogd`, `sshd`, `docker`, `tlp`, `thermald`, `zramen`, `greetd`, `bluetoothd`).
- `runit/custom/`: Custom `runit` service scripts.
- `system/`: System-level `/etc/` configuration files:
  - `system/tlp/99-void-minimal.conf` -> `/etc/tlp.d/99-void-minimal.conf` (zero-lag power profile: `CPU_BOOST_ON_BAT=1`, `balance_performance` on AC and battery)
  - `system/greetd/config.toml` -> `/etc/greetd/config.toml` (VT7 `tuigreet` login -> `os-sway-session`)
  - `system/xorg/30-touchpad.conf` -> `/etc/X11/xorg.conf.d/30-touchpad.conf` (`libinput` tap-to-click for Xorg fallback)
- `config/`: Configuration files for `bash`, `doom`, `dunst`, `ghostty`, `git`, `gtk-3.0`, `gtk-4.0`, `i3`, `i3status`, `nvim`, `sway`, `theme`, `tmux`, `wallpaper`, and `xinit`.
- `scripts/`: Modular Bash scripts (`*.sh`):
  - `os.sh`: Unified CLI dispatcher (`os status`, `os fetch`, `os bt`, `os theme`, `os lock`, `os map`, `os reconcile`, `os apply <target>`).
  - `obsidian.sh`: Launches Flatpak Obsidian with native Wayland flags on Sway.
  - `os-emacs-apply.sh`: Installs `emacs-pgtk` + `libvterm-devel`, clones/syncs Doom Emacs, and verifies Void themes (`os apply emacs`).
  - `os-lock.sh`: Theme-aware `swaylock` (Wayland) / `i3lock` (X11) screen lock with Void dark and light images (`os lock`).
  - `os-login-apply.sh`: Installs and enables `greetd` + `tuigreet` boot login on VT7 (`os apply login`).
  - `os-map.sh`: Launches the Go system dependency map web app on `http://127.0.0.1:8080` (`os map`).
  - `os-power-apply.sh`: Installs and activates `tlp`, `thermald`, and `zramen` (`os apply power`).
  - `os-reconcile.sh`: Checks symlinks, detects drift, and commits dotfiles safely (`os reconcile`).
  - `os-sway-apply.sh`: Installs and activates Sway/Wayland, PipeWire + WirePlumber + ALSA, Bluetooth (`bluez`), XDG portals, emoji fonts, VA-API, `emacs-pgtk`, `greetd`, and tuned TLP (`os apply sway`).
  - `os-sway-session.sh`: Wayland session wrapper invoked by `greetd` (`dbus-run-session sway`).
  - `os-sys-apply.sh`: Installs Kubernetes, load-testing, RPC, and eBPF tools and verifies `docker` (`os apply sys`).
  - `os-theme.sh`: Switches Void dark and Plan 9 light themes live across Sway, `i3`, `i3status`, Ghostty, `dunst`, `tmux`, Neovim, Doom Emacs, GTK 3/4, `gsettings`, and `bash` (`os theme`).
- `bin/`: Clean `PATH` entrypoints (relative symlinks to `../scripts/*.sh`), added to `PATH` by `.bashrc`:
  - `bin/os` -> `../scripts/os.sh`
  - `bin/obsidian` -> `../scripts/obsidian.sh`
  - `bin/os-sway-session` -> `../scripts/os-sway-session.sh`
- `web/`: Go static web app that renders the system dependency map (`os map`).
- `private/`: Local folder for secrets, keys, and `rclone.conf`. Git ignores this folder.

## Setup on a Fresh Void Linux Install

One command reproduces the entire OS, including Sway, PipeWire, Bluetooth, Obsidian, and Doom Emacs:

1. Install `git` and `bash`:
   ```sh
   sudo xbps-install -Sy git bash
   ```
2. Clone this repository and run `bootstrap.sh`:
   ```sh
   git clone https://github.com/kdiffin/os.git ~/os && cd ~/os && ./bootstrap.sh
   ```
3. Reboot and log in via `tuigreet` on VT7 (starts Sway automatically via `os-sway-session`).

## Sway Keybindings

- `Super + Enter`: Open Ghostty terminal.
- `Super + d`: Open `wmenu-run` launcher.
- `Ctrl + Shift + b`: Open Chromium (Wayland native with touchpad navigation).
- `Super + Shift + q`: Close focused window.
- `Super + Shift + s` / `Print`: Copy selected area or full screen to clipboard (`grim` + `slurp` + `wl-copy`).
- `Super + Shift + n`: Toggle `gammastep` night light (`4000K`).
- `Super + Shift + x`: Lock screen (`os lock` -> `swaylock`).
- `Super + h/j/k/l` / `Super + Shift + h/j/k/l`: Focus or move windows.
- `Super + b` / `Super + v` / `Super + e`: Split horizontal, vertical, or toggle split.
- `Super + 1..9` / `Super + Shift + 1..9`: Switch or move window to workspace.
- `Super + Shift + r` or `Super + Shift + c`: Reload Sway config and status bar.
- `Super + Shift + e`: Exit Sway.
- Media and brightness keys: Volume (`pamixer`) and backlight (`brightnessctl`), active even when locked.

## Desktop, Audio, Bluetooth, and Power

- **Wayland & Sway** (`config/sway/config`): Native `libinput` touchpad tap-to-click, fast keyboard repeat (`250ms` / `40Hz`), `swayidle` auto-lock (`5m`) and display off (`10m`), `wl-clip-persist` clipboard persistence, `xdg-desktop-portal-wlr` + `xdg-desktop-portal-gtk` screen sharing, `noto-fonts-emoji`, and Intel VA-API (`intel-media-driver` + `libva-utils`).
- **Audio**: `pipewire` starts with Sway and spawns `wireplumber` and `pipewire-pulse` via `/etc/pipewire/pipewire.conf.d/`, with ALSA routed through `/etc/alsa/conf.d/`.
- **Bluetooth**: `bluez` (`bluetoothd` runit service) managed with `os bt` (`status`, `on`, `off`, `scan`, `devices`, `connect <mac>`, `disconnect [mac]`, `ctl`).
- **Power** (`system/tlp/99-void-minimal.conf`): Tuned for zero-lag coding on AC and battery (`CPU_BOOST_ON_BAT=1`, `CPU_ENERGY_PERF_POLICY_ON_BAT=balance_performance`, `thermald`, and `zramen`).

## Terminal, Editors, and Shell Defaults

- **Ghostty** (`config/ghostty/config`): Minimal Void dark (`#242424`) and Plan 9 light (`#efefea`) themes switched via `os theme`, no titlebar, no tabs.
- **Bash** (`config/bash/.bashrc`): Minimal Void prompt with trimmed path, git branch, dirty flag (`*`), exit status color on `›`, `stty -ixon` so `Ctrl+S` works in `nvim`, and tab completion for `os`.
- **Neovim 0.13** (`config/nvim/init.lua`, `config/nvim/lua/lsp.lua`): Stock zero-plugin setup with floating `fzf`/`rg` pickers (`Space Space`, `Space /`), floating terminal (`Ctrl+/`), `Ctrl+s` save, Wayland/X11 async clipboard (`wl-copy`/`xclip`), and native LSP (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`).
- **Doom Emacs** (`config/doom/`): Native Wayland GUI `emacs-pgtk` with Void dark/light themes synced by `os theme`, Eglot wired to Void LSP binaries, Org-mode + Org-babel, Magit, and `vterm`.
- **Theme Switcher** (`os theme` / `scripts/os-theme.sh`): Run `os theme toggle` to switch Void dark and Plan 9 light live across Sway, `i3`, `i3status`, Ghostty, `dunst`, `tmux`, Neovim, Doom Emacs, GTK 3/4 (`config/gtk-3.0/`, `config/gtk-4.0/`, `gsettings`), and `bash`.
- **Shell tools**:
  - `Ctrl+R`: Fuzzy command history search (`fzf`).
  - `Ctrl+T`: Fuzzy file search (`fzf` + `fd`).
  - `Alt+C`: Fuzzy directory jump (`fzf`).
  - `z <dir>` / `zi`: Smart directory jump (`zoxide`).
  - `rg <pattern>`: Fast text search (`ripgrep`).
  - `os fetch`: Show system information (`fastfetch`).

## Dotfiles Workflow

All configs in `~/os/config/` are symlinked to `~/.config/` or `~`. When you edit a linked file, you edit the repository file directly.

1. Run `os apply links` (or `./bootstrap.sh --links`) only when you add a new config folder or home dotfile.
2. Check live system status, symlinks, package/service drift, and git changes:
   ```sh
   os status
   os reconcile --status
   ```
3. Auto-fix links and commit changes (never commits `private/`):
   ```sh
   os reconcile --sync
   ```
4. Run a continuous reconciliation loop (every 5 minutes):
   ```sh
   os reconcile --watch 300
   ```
5. Open the interactive dependency map web app on `http://127.0.0.1:8080`:
   ```sh
   os map
   ```

See `REVIEW.md` for the system change summary, edit-and-reload map, and verification checklist.
All open tasks and future plans live in `ROADMAP.md`.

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
