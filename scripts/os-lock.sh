#!/usr/bin/env bash
# Minimal Void-themed screen lock (dark #1c1c1c / Plan 9 light #e6e6e0).
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
theme="dark"
for f in "$HOME/.config/theme/current" "$REPO_DIR/config/theme/current"; do
    [[ -r "$f" ]] && { read -r theme < "$f" || true; break; }
done

if [[ "$theme" == "light" ]]; then
    BG="e6e6e0"; IMG_NAME="lock-light.png"
    BAR="9a9a94ff"; INSIDE="e6e6e0cc"; SEP="e6e6e0ff"; TEXT="1a1a1aff"
    KEY="1a1a1aff"; BS="6e6e68ff"; VERIF="2b6b47ff"; WRONG="9c3030ff"
else
    BG="1c1c1c"; IMG_NAME="lock-dark.png"
    BAR="555555ff"; INSIDE="1c1c1ccc"; SEP="1c1c1cff"; TEXT="e6e6e6ff"
    KEY="ffffffff"; BS="888888ff"; VERIF="78a88cff"; WRONG="c28e8eff"
fi

IMG=""
for p in "$HOME/.config/wallpaper/$IMG_NAME" "$REPO_DIR/config/wallpaper/$IMG_NAME"; do
    [[ -f "$p" ]] && { IMG="$p"; break; }
done

# Wayland (swaylock): daemonize (-f) so swayidle before-sleep waits until locked
if [[ -n "${WAYLAND_DISPLAY:-}" ]] && command -v swaylock >/dev/null 2>&1; then
    if pgrep -u "$(id -u)" -x swaylock >/dev/null 2>&1; then
        exit 0
    fi
    bg_args=(-c "$BG")
    [[ -n "$IMG" ]] && bg_args=(-c "$BG" -i "$IMG" -s fill)
    exec swaylock -f -e "${bg_args[@]}" \
        --ring-color="$BAR" --inside-color="$INSIDE" \
        --line-color="$BAR" --separator-color="$SEP" --text-color="$TEXT" \
        --key-hl-color="$KEY" --bs-hl-color="$BS" \
        --ring-ver-color="$VERIF" --inside-ver-color="$INSIDE" --text-ver-color="$VERIF" \
        --ring-wrong-color="$WRONG" --inside-wrong-color="$INSIDE" --text-wrong-color="$WRONG" \
        --ring-clear-color="$BAR" --inside-clear-color="$INSIDE" --text-clear-color="$TEXT" \
        "$@"
fi

help_out="$(i3lock --help 2>&1 || true)"
if [[ "$help_out" == *"--bar-indicator"* ]]; then
    bg_args=(-c "$BG")
    [[ -n "$IMG" ]] && bg_args=(-i "$IMG" --fill)
    exec i3lock -e "${bg_args[@]}" --bar-indicator --bar-base-width=2 \
        --bar-color="$BAR" --keyhl-color="$KEY" --bshl-color="$BAR" \
        --ringver-color="$VERIF" --ringwrong-color="$WRONG" \
        --verif-color="$VERIF" --wrong-color="$WRONG" "$@"
fi

[[ -n "$IMG" ]] && exec i3lock -e -i "$IMG" "$@"
exec i3lock -e -c "$BG" "$@"
