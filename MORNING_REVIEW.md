# Morning Review Guide

Use this guide to review the overnight Void Linux setup, run the one-line Docker/k3d fix, and verify your system.

## First Thing This Morning (1 Command)

> [!IMPORTANT]
> **Void `iptables` / `ip6tables` 1-second crash-loop fix**
>
> Void enables `/var/service/iptables` and `/var/service/ip6tables` by default without an `/etc/iptables/iptables.rules` file. Because no rules file exists, their `finish` script loops every 1 second, flushes Docker's `DOCKER-FORWARD` chain on every tick, breaks container networking, and wastes battery.
>
> `bootstrap.sh` and `bin/os-sys-apply` now remove these empty services automatically on future runs. Run this single command now to stop the loop, restart Docker, and start a local `k3d` cluster:
>
> ```sh
> sudo rm /var/service/iptables /var/service/ip6tables && sudo sv restart docker && k3d cluster create dev --agents 1 --wait
> ```

## 1. Summary of Overnight Work

- **Base OS & Packages**: Void Linux (glibc) with `runit`. `packages/xbps.txt` tracks 121 packages and `runit/services.txt` tracks 12 enabled services.
- **Boot Login (`greetd` + `tuigreet`)**: Minimal TUI greeter on VT7 starts `startx` after login. TTY1 to TTY6 stay available as rescue consoles.
- **Xorg & `i3` Desktop**: Minimal X11 session with `i3`, `dmenu`, `i3status`, `dunst`, `maim` + `xclip` screenshots, `pamixer` / `brightnessctl` keys, and Void wallpapers (`feh`).
- **Touchpad**: Xorg `libinput` drop-in (`/etc/X11/xorg.conf.d/30-touchpad.conf`) enables tap-to-click with `lrm` button mapping.
- **Power, Thermal & Memory**: `tlp` (`99-void-minimal.conf`), `thermald`, `zramen` compressed swap, and X11 DPMS timers (`xset`).
- **Live Theme Switcher (`os-theme`)**: Switches between Void dark (`#242424`) and Plan 9 light (`#efefea`) across Ghostty, `i3`, `i3status`, `dunst`, `tmux`, Neovim, and `bash`.
- **Lockscreen (`os-lock`)**: Theme-aware `i3lock` wrapper using dedicated Void dark (`lock-dark.png`) and Plan 9 light (`lock-light.png`) images.
- **Terminal & Shell**: `ghostty`, `tmux` (`screen-256color`, transparent top bar, vim pane navigation, `fzf` session switcher), and `bash` (Void prompt, `stty -ixon` for `Ctrl+S`, `fzf`/`fd`/`rg`/`bat`/`zoxide`/`eza`, and `k`/`kgp`/`kgs`/`kga` Kubernetes aliases).
- **Stock Neovim 0.13 + Native LSP (Speed-Tuned)**: Zero-plugin `init.lua` and `lua/lsp.lua` with floating `fzf`/`rg` pickers, persistent floating terminal, `Ctrl+S` save, Void dark/light colorschemes, lazy per-filetype native LSP (`gopls`, `clangd`, `pyright`, `yaml-language-server`, `markdown-oxide`, `bash-language-server`, `lua-language-server`), and async clipboard sync.
- **Systems & Distributed Stack**: 20 systems, Kubernetes, load-testing, RPC, and eBPF packages installed alongside `docker` via `bin/os-sys-apply`.
- **Dotfiles, Sync & System Map**: `bootstrap.sh`, `os-reconcile` (daily `9:00 AM` schedule active), and the Go `os-map` web app (`~/os/web/`).

## 2. Omarchy Backup Restoration (Complete & Verified)

All personal and work directories restored from Google Drive and verified with `rclone check --one-way` (**0 diffs**).

| Destination | Size | Files | Status |
| --- | ---: | ---: | --- |
| `~/Work` | 492M | 219 | Verified (0 diffs) |
| `~/personal` | 787M | 3,900 | Verified (0 diffs) |
| `~/Pictures` | 119M | 453 | Verified (0 diffs) |
| `~/Videos` | 14M | 6 | Verified (0 diffs) |
| `~/books` | 148M | 18 | Verified (0 diffs) |
| `~/production-export-2026-09-11t10-42-19-027z` | 190M | 533 | Verified (0 diffs) |
| `~/pt` | 140K | 10 | Verified (0 diffs) |
| `~/test` | 216K | 33 | Verified (0 diffs) |
| `~/humanitarian` | 8K | 1 | Verified (0 diffs) |
| `~/os/private` | 8K | 1 | `rclone.conf` preserved (untracked) |
| **Total** | **~1.75 GiB** | **5,173** | **0 diffs (`rclone check --one-way`)** |

- **Disk usage**: `15G` used / `113G` free.
- **Safely skipped items** (still stored safely on Google Drive):
  - Old Omarchy `.config/` directory (skipped so it does not overwrite Void dotfiles).
  - 11 loose root-level `.mp4`, `.tar.gz`, and note files (~1.25 GiB).

## 3. Neovim Speed Optimization & Benchmarks

Stock Neovim 0.13 was profiled in a real PTY and tuned for minimal latency.

| Benchmark | Before | After | Change / Notes |
| --- | ---: | ---: | --- |
| Empty startup | `23.8 ms` | `14.1 ms` | `-41%` (min `9.7 ms`) |
| Real PTY edit loop (`50× yy+dd+p+u`) | `173.8 ms` | `48.7 ms` | `3.6×` faster (eliminated 100 sync `xclip` forks; pure in-memory `dd`/`x`/`c`, debounced async `xclip` on `y`, plus `Space y` / `Space p`) |
| Real TUI scroll (`500× j`, 5k-line Go) | `140.3 ms` | `49.7 ms` | `2.8×` faster (pure C statusline, `synmaxcol = 240`, `cursorline = false`) |
| `<Esc>` to `InsertLeave` | `50.3 ms` | `10.2 ms` | `4.9×` faster (`ttimeoutlen = 10`) |
| `gopls` attach | `75.3 ms` | `43.0 ms` | `-43%` (lazy per-filetype LSP enable) |

- **Note on `~/.local/share/nvim`**: `731M` of old LazyVim/Mason cache (`mason/` 565M, `lazy/` 151M) was left intact because `site/queries` symlinks into `lazy/nvim-treesitter`. Do not delete `lazy/` until you replace those query symlinks.

## 4. Systems & Distributed Stack

Installed and verified via `bin/os-sys-apply` and tracked in `packages/xbps.txt`:

- **Containers & Kubernetes**: `docker`, `kubectl`, `k3d`, `kubernetes-helm`, `k9s`, `stern`, `kustomize`
- **Load Testing & Benchmarks**: `vegeta`, `hey`, `hyperfine`, `iperf3`, `fio`
- **RPC, Protobuf & WebSockets**: `grpcurl`, `protobuf`, `buf`, `websocat`
- **eBPF, Profiling & Packet Analysis**: `bpftrace`, `bpftool`, `perf`, `valgrind`, `wireshark`
- **Shell Aliases** (`config/bash/.bashrc`): `k` (`kubectl`), `kgp` (`kubectl get pods`), `kgs` (`kubectl get svc`), `kga` (`kubectl get all`)

## 5. Git & Sync Status

- **GitHub (`origin/main`)**: All overnight commits are pushed and synced to `https://github.com/kdiffin/os` (`main...origin/main`).
- **Automated Drift Check**: Daily `9:00 AM` `os-reconcile` schedule is active.
- **Privacy**: `~/os/private/` remains git-ignored and untouched by git.

## 6. How to Review Commits Yourself

Run `lg` (`lazygit`) inside `~/os` to browse all commits interactively, or run:

```sh
git -C ~/os log -n 15 --oneline
git -C ~/os show --stat HEAD
```

## 7. Where Every Config Lives (Edit & Reload Map)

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
| Systems stack | `~/os/bin/os-sys-apply`, `~/os/packages/xbps.txt` | Void `xbps` + `/var/service/docker` | Run `os-sys-apply` |
| Packages | `~/os/packages/xbps.txt` | Void `xbps` database | Run `./bootstrap.sh` or `sudo xbps-install -S <pkg>` |
| Services | `~/os/runit/services.txt` | `/var/service/<name>` | Run `./bootstrap.sh` and `sudo sv status /var/service/*` |
| System map | `~/os/web/` (`main.go`, `static/*`) | `~/os/bin/os-map` | Run `os-map` and open `http://127.0.0.1:8080` |

## 8. Morning 2-Minute Verification Checklist

1. **Apply the `iptables` fix and create your local `k3d` cluster**:
   ```sh
   sudo rm /var/service/iptables /var/service/ip6tables && sudo sv restart docker && k3d cluster create dev --agents 1 --wait
   kga
   ```
2. **Test live theme switching**:
   ```sh
   os-theme toggle
   os-theme status
   os-theme toggle
   ```
   Verify that Ghostty, `i3`, `i3status`, `dunst`, `tmux`, Neovim, and `bash` switch cleanly between Plan 9 light and Void dark.
3. **Check battery draw on battery power**:
   Unplug the AC adapter, wait 15 seconds, and run:
   ```sh
   cat /sys/class/power_supply/BAT0/power_now
   sudo tlp-stat -b
   ```
   (Divide `power_now` by `1000000` for Watts.)
4. **Verify speed-tuned Neovim 0.13 + native LSP**:
   Open a `.go`, `.py`, or `.yaml` file in `nvim` and test:
   - `gd` (go to definition) and `K` (hover docs)
   - `Space Space` (fuzzy find files with `fd` + `fzf`)
   - `Space /` (live grep with `rg` + `fzf`)
   - `Space y` / `Space p` (explicit system clipboard copy/paste)
   - `Ctrl+/` (toggle persistent floating terminal)
   - `Ctrl+s` (save buffer)
5. **Check dotfiles state and system map**:
   ```sh
   os-reconcile --status
   os-map
   ```
   Open `http://127.0.0.1:8080` to verify packages, services, symlinks, and `/etc/` configs.

## 9. Addendum: Sway (Wayland), Doom Emacs, PipeWire, Bluetooth & TLP Migration

The desktop moved from Xorg/`i3` to native Wayland (`sway`) while keeping `i3`/Xorg files as a fallback:

- **Sway on Wayland** (`config/sway/`, `bin/os-sway-session`): `greetd`/`tuigreet` launches `os-sway-session` (`dbus-run-session sway`) on VT7. Uses `wmenu-run` (`Super+d`), `swaylock` (`os-lock`, `Super+Shift+x`), `swayidle` auto-lock/DPMS, `grim` + `slurp` + `wl-copy` screenshots (`Super+Shift+s` / `Print`), `wl-clip-persist`, `gammastep` night light (`Super+Shift+n`), `xdg-desktop-portal-wlr` + `xdg-desktop-portal-gtk`, `noto-fonts-emoji`, and `libva-utils`.
- **Doom Emacs (`emacs-pgtk`)** (`config/doom/`, `bin/os-emacs-apply`): Native Wayland GUI Emacs with Void dark/light themes synced by `os-theme`, Eglot wired to Void LSP servers, Org-babel, Magit, and `vterm`. `bootstrap.sh` clones and installs Doom Emacs automatically on fresh machines.
- **PipeWire & Bluetooth**: PipeWire spawns `wireplumber` and `pipewire-pulse` via `/etc/pipewire/pipewire.conf.d/`, routes ALSA via `/etc/alsa/conf.d/`, and enables `bluetoothd` (`bluez`) in `runit`.
- **Tuned Zero-Lag TLP & Cleanup**: `system/tlp/99-void-minimal.conf` enables `CPU_BOOST_ON_BAT=1` and `balance_performance` on battery; `os-sway-apply` and `bootstrap.sh` disable obsolete `touchegg` and empty `iptables`/`ip6tables` services. `bin/obsidian` passes Wayland flags automatically.

### Single Apply Command (Existing System)

Run one command and reboot to switch into Sway:

```sh
os-sway-apply && sudo reboot
```

