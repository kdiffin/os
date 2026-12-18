#!/usr/bin/env bash
# Switch between dark (Void gray) and light (Plan 9 / Void paper) themes.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
THEME_FILE="$REPO_DIR/config/theme/current"

usage() {
    echo "Usage: os theme [dark|light|toggle|status]" >&2
    exit 1
}

read_current() {
    local cur="dark"
    if [[ -r "$THEME_FILE" ]]; then
        read -r cur < "$THEME_FILE" || true
    fi
    case "$cur" in
        dark|light) printf '%s\n' "$cur" ;;
        *) printf 'dark\n' ;;
    esac
}

cmd="${1:-status}"
if [[ $# -gt 1 ]]; then
    usage
fi

case "$cmd" in
    status)
        read_current
        exit 0
        ;;
    dark|light)
        theme="$cmd"
        ;;
    toggle)
        if [[ "$(read_current)" == "dark" ]]; then
            theme="light"
        else
            theme="dark"
        fi
        ;;
    -h|--help|help)
        usage
        ;;
    *)
        usage
        ;;
esac

# Update active theme state and relative config symlinks
mkdir -p "$REPO_DIR/config/theme"
printf '%s\n' "$theme" > "$THEME_FILE"

ln -sfn "theme-${theme}.conf" "$REPO_DIR/config/ghostty/theme.conf"
ln -sfn "theme-${theme}.conf" "$REPO_DIR/config/i3/theme.conf"
ln -sfn "theme-${theme}.conf" "$REPO_DIR/config/sway/theme.conf"
ln -sfn "config-${theme}" "$REPO_DIR/config/i3status/config"
ln -sfn "dunstrc-${theme}" "$REPO_DIR/config/dunst/dunstrc"
ln -sfn "theme-${theme}.conf" "$REPO_DIR/config/tmux/theme.conf"

# Sync GTK 3/4 dark/light preference and xdg-desktop-portal color-scheme
gtk_dark=1
gsettings_scheme="prefer-dark"
if [[ "$theme" == "light" ]]; then
    gtk_dark=0
    gsettings_scheme="prefer-light"
fi
for gtk_dir in gtk-3.0 gtk-4.0; do
    ini="$REPO_DIR/config/$gtk_dir/settings.ini"
    mkdir -p "$REPO_DIR/config/$gtk_dir"
    if [[ -f "$ini" ]] && grep -q '^gtk-application-prefer-dark-theme=' "$ini"; then
        sed -i "s/^gtk-application-prefer-dark-theme=.*/gtk-application-prefer-dark-theme=${gtk_dark}/" "$ini"
    elif [[ -f "$ini" ]]; then
        printf 'gtk-application-prefer-dark-theme=%s\n' "$gtk_dark" >> "$ini"
    else
        printf '[Settings]\ngtk-application-prefer-dark-theme=%s\n' "$gtk_dark" > "$ini"
    fi
done
if command -v gsettings >/dev/null 2>&1; then
    gsettings set org.gnome.desktop.interface color-scheme "$gsettings_scheme" >/dev/null 2>&1 || true
fi

runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"

# Auto-detect Wayland/Sway display and IPC socket (works from tmux, cron, or subshells)
if [[ -z "${WAYLAND_DISPLAY:-}" && -z "${DISPLAY:-}" ]] && pgrep -u "$(id -u)" -x sway >/dev/null 2>&1; then
    shopt -s nullglob
    for w in "$runtime_dir"/wayland-[0-9]*; do
        [[ -S "$w" && -O "$w" ]] || continue
        export WAYLAND_DISPLAY="$(basename "$w")"
        break
    done
    shopt -u nullglob
fi
if [[ -n "${WAYLAND_DISPLAY:-}" && ! -S "${SWAYSOCK:-}" ]]; then
    shopt -s nullglob
    for s in "$runtime_dir"/sway-ipc."$(id -u)".*.sock; do
        [[ -S "$s" && -O "$s" ]] || continue
        export SWAYSOCK="$s"
        break
    done
    shopt -u nullglob
fi

# Auto-detect X11 display and i3 socket when Wayland is not active
if [[ -z "${WAYLAND_DISPLAY:-}" && -z "${DISPLAY:-}" && -S /tmp/.X11-unix/X0 ]]; then
    export DISPLAY=":0"
fi
if [[ -z "${WAYLAND_DISPLAY:-}" && -n "${DISPLAY:-}" && ! -S "${I3SOCK:-}" ]] && command -v i3 >/dev/null 2>&1; then
    i3_sock="$(i3 --get-socketpath 2>/dev/null || true)"
    if [[ -n "$i3_sock" && -S "$i3_sock" ]]; then
        export I3SOCK="$i3_sock"
    fi
fi

# Live reload Sway/Wayland or X11/i3 wallpaper, bar, and dunst
if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    if [[ "$theme" == "light" ]]; then
        bg_hex="#efefea"
        wallpaper="$HOME/.config/wallpaper/void-light.png"
    else
        bg_hex="#242424"
        wallpaper="$HOME/.config/wallpaper/void-gray.png"
    fi

    # Sway reload applies theme.conf (borders, bar, i3status, wmenu-run, and swaybg wallpaper)
    sway_reloaded=false
    if command -v swaymsg >/dev/null 2>&1; then
        sway_args=(-q)
        [[ -S "${SWAYSOCK:-}" ]] && sway_args=(-s "$SWAYSOCK" -q)
        if swaymsg "${sway_args[@]}" reload >/dev/null 2>&1; then
            sway_reloaded=true
        fi
    fi
    if [[ "$sway_reloaded" == false ]] && command -v swaybg >/dev/null 2>&1 && [[ -f "$wallpaper" ]]; then
        pkill -u "$(id -u)" -x swaybg >/dev/null 2>&1 || true
        WAYLAND_DISPLAY="$WAYLAND_DISPLAY" nohup swaybg -m fill -c "$bg_hex" -i "$wallpaper" >/dev/null 2>&1 </dev/null &
    fi

    if command -v dunstctl >/dev/null 2>&1 && dunstctl reload "$HOME/.config/dunst/dunstrc" >/dev/null 2>&1; then
        :
    elif command -v dunst >/dev/null 2>&1; then
        pkill -u "$(id -u)" -x dunst >/dev/null 2>&1 || true
        WAYLAND_DISPLAY="$WAYLAND_DISPLAY" nohup dunst >/dev/null 2>&1 </dev/null &
        sleep 0.1
    fi
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Theme" "${theme} mode" >/dev/null 2>&1 || true
    fi
elif [[ -n "${DISPLAY:-}" ]]; then
    if [[ "$theme" == "light" ]]; then
        bg_hex="#efefea"
        wallpaper="$HOME/.config/wallpaper/void-light.png"
    else
        bg_hex="#242424"
        wallpaper="$HOME/.config/wallpaper/void-gray.png"
    fi

    if command -v xsetroot >/dev/null 2>&1; then
        xsetroot -solid "$bg_hex" >/dev/null 2>&1 || true
    fi
    if command -v feh >/dev/null 2>&1 && [[ -f "$wallpaper" ]]; then
        feh --no-fehbg --bg-fill "$wallpaper" >/dev/null 2>&1 || true
    fi
    if command -v i3-msg >/dev/null 2>&1 && [[ -S "${I3SOCK:-}" ]]; then
        i3-msg -s "$I3SOCK" -q restart >/dev/null 2>&1 || true
    elif command -v i3-msg >/dev/null 2>&1; then
        i3-msg -q restart >/dev/null 2>&1 || true
    fi
    if command -v dunstctl >/dev/null 2>&1 && dunstctl reload "$HOME/.config/dunst/dunstrc" >/dev/null 2>&1; then
        :
    elif command -v dunst >/dev/null 2>&1; then
        pkill -x dunst >/dev/null 2>&1 || true
        DISPLAY="$DISPLAY" nohup dunst >/dev/null 2>&1 </dev/null &
        sleep 0.1
    fi
    if command -v notify-send >/dev/null 2>&1; then
        notify-send "Theme" "${theme} mode" >/dev/null 2>&1 || true
    fi
fi

# Live reload tmux if a server is running
if command -v tmux >/dev/null 2>&1 && tmux list-sessions >/dev/null 2>&1; then
    tmux source-file "$HOME/.config/tmux/tmux.conf" >/dev/null 2>&1 || true
fi

# Live reload open Neovim sessions over RPC
if command -v nvim >/dev/null 2>&1; then
    nvim_scheme="void"
    [[ "$theme" == "light" ]] && nvim_scheme="void-light"
    runtime_dir="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
    user_name="${USER:-$(id -un)}"
    shopt -s nullglob
    for sock in \
        "$runtime_dir"/nvim.*.0 \
        /tmp/nvim.*/0 \
        /tmp/nvim.*/nvim.*.0 \
        /tmp/nvim."$user_name"/*/0 \
        /tmp/nvim."$user_name"/*/nvim.*.0
    do
        [[ -S "$sock" && -O "$sock" ]] || continue
        if command -v timeout >/dev/null 2>&1; then
            timeout 1 nvim --server "$sock" --remote-expr "execute('colorscheme $nvim_scheme')" >/dev/null 2>&1 || true
        else
            nvim --server "$sock" --remote-expr "execute('colorscheme $nvim_scheme')" >/dev/null 2>&1 || true
        fi
    done
    shopt -u nullglob
fi

# Live reload running Emacs GUI/daemon via emacsclient
if command -v emacsclient >/dev/null 2>&1; then
    emacs_expr="(when (fboundp 'void/apply-theme) (void/apply-theme \"${theme}\"))"
    if command -v timeout >/dev/null 2>&1; then
        timeout 2 emacsclient --eval "$emacs_expr" >/dev/null 2>&1 || true
    else
        emacsclient --eval "$emacs_expr" >/dev/null 2>&1 || true
    fi
fi

# Live reload Ghostty via GTK DBus GAction when single-instance is registered
ghostty_reloaded=false
if [[ -n "${WAYLAND_DISPLAY:-}${DISPLAY:-}" ]] && command -v gdbus >/dev/null 2>&1; then
    if gdbus call --session \
        --dest org.freedesktop.DBus \
        --object-path /org/freedesktop/DBus \
        --method org.freedesktop.DBus.NameHasOwner com.mitchellh.ghostty 2>/dev/null | grep -q 'true'; then
        if gdbus call --session \
            --dest com.mitchellh.ghostty \
            --object-path /com/mitchellh/ghostty \
            --method org.gtk.Actions.Activate reload-config "[]" "{}" >/dev/null 2>&1; then
            ghostty_reloaded=true
        elif command -v gapplication >/dev/null 2>&1 && gapplication action com.mitchellh.ghostty reload-config >/dev/null 2>&1; then
            ghostty_reloaded=true
        fi
    fi
fi

echo "Theme set to: $theme"
if pgrep -x ghostty >/dev/null 2>&1; then
    if [[ "$ghostty_reloaded" == false ]]; then
        echo "Ghostty: press Ctrl+Shift+, to reload existing windows"
    elif [[ "$(pgrep -xc ghostty 2>/dev/null || echo 0)" -gt 1 ]]; then
        echo "Ghostty: reloaded single-instance windows (press Ctrl+Shift+, in older standalone windows)"
    fi
fi
