# my dotfiles / config

  <img src="assets/systemd.png" align="right" alt="systemd bad" width="300px" />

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

<p align="center">
  <img src="assets/desktop.png" alt="Void Linux Sway Desktop" width="95%" />
</p>

<br />


`os map` and the `os` command

the `os` command is a CLI tool used to manage bluetooth, config reconcilliation (`os reconcile`), fastfetch, theme (light dark etc), and core utils installation w/ configs (nvim, tmux sway etc.)

`os map` shows a map of all of important system utilities and packages installed on this machine. It's a nodep web server written in go that reads `xbps.txt` and other folders in this repo.

<br clear="right" />

<p align="center">
  <img width="480" alt="os CLI output" src="https://github.com/user-attachments/assets/245faf27-c219-4081-af44-81058cb9e129" />
</p>

<p align="center">
  <img width="95%" alt="image" src="https://github.com/user-attachments/assets/9950784f-f219-47b9-9fae-5b6b1a63b7c4" />
</p>

<p align="center">
  <img width="95%" alt="image" src="https://github.com/user-attachments/assets/8866a2f7-6f2f-4ca3-a851-1ccd3de3d46a" />
</p>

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
  - `os-reconcile.sh`: Checks symlinks, warns on package/service drift without auto-editing manifests, and repairs links or commits dotfiles with `--sync` (`os reconcile`).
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
