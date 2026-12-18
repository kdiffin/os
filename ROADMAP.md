# System Roadmap

This document lists open manual tasks and future plans for the Void Linux system.

## Table of Contents

- [1. Manual Tasks](#1-manual-tasks)
  - [Host Firewall (Recommended on Shared or Public Wi-Fi)](#host-firewall-recommended-on-shared-or-public-wi-fi)
- [2. Future Plans](#2-future-plans)
  - [Unified OS TUI (`os tui` / Settings)](#unified-os-tui-os-tui--settings)

## 1. Manual Tasks

### Host Firewall (Recommended on Shared or Public Wi-Fi)

Void currently has no active inbound host firewall (empty `iptables`/`ip6tables` services were disabled to stop the Docker flush loop). Adding a host firewall protects `sshd` (port 22), published `k3d`/Docker ports, and local dev servers when you connect to shared or public Wi-Fi.

Two clean options:

1. **Configure a default-deny inbound firewall (`nftables` or `ufw`)**:
   - Drop unsolicited inbound traffic on `wlp0s20f3`.
   - Allow loopback (`lo`), outbound traffic, established/related connections, and Docker/`k3d` bridge traffic (`docker0`, `br-*`).
   - Add the firewall package to `packages/xbps.txt` and its `runit` service to `runit/services.txt` so `./bootstrap.sh` reproduces it.
2. **Disable `sshd` if incoming SSH is not needed**:
   - Remove `/var/service/sshd` (`sudo rm /var/service/sshd`) and remove `sshd` from `runit/services.txt`.

## 2. Future Plans

### Unified OS TUI (`os tui` / Settings)

Build one terminal UI in Go with **Bubble Tea** to configure and inspect the whole OS from a single place. Follow Unix simplicity and *A Philosophy of Software Design* (deep, small modules; minimal state; delegate real work to existing CLI tools instead of reimplementing them):

- **Audio & display controls**: Adjust display brightness (`brightnessctl`), control volume/mute and switch audio outputs/mics (`wpctl` / `pactl`), toggle `gammastep` night light (`4000K`), and switch Void dark / Plan 9 light themes (`os theme toggle`).
- **Power & lab switchboard**: Show live battery wattage and TLP mode (`ac` / `bat` / IdeaPad conservation), start or stop the `k3d` `dev` cluster in one keypress to save battery, and inspect `runit` service status.
- **Connectivity shortcuts**: Toggle Bluetooth and connect paired devices (`os bt`), and jump into `nmtui` for Wi-Fi.
- **Monitors & tools**: Launch `btop` automatically for live system monitoring, plus one-key jumps to `k9s`, `lazygit`, `os fetch`, and `os reconcile --sync`.
- **Config & keybind browser**: List every tracked config (`sway`, `nvim`, `doom`, `ghostty`, `tmux`, `bash`, `tlp`, `greetd`) with its path and symlink status, open any file directly in `nvim`, and provide a searchable keybind cheat-sheet.
