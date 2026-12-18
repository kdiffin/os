#!/usr/bin/env bash
# Sway Wayland session wrapper launched by greetd.
set -euo pipefail

export PATH="$HOME/os/bin:$HOME/.local/bin:$HOME/.config/emacs/bin${PATH:+:$PATH}"
export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=sway
export XDG_SESSION_DESKTOP=sway
export MOZ_ENABLE_WAYLAND=1
export ELECTRON_OZONE_PLATFORM_HINT=auto
export SDL_VIDEODRIVER=wayland
export _JAVA_AWT_WM_NONREPARENTING=1

exec dbus-run-session sway
