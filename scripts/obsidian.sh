#!/usr/bin/env bash
set -euo pipefail

if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
    exec flatpak run md.obsidian.Obsidian \
        --ozone-platform-hint=auto \
        --enable-features=WaylandWindowDecorations \
        "$@"
fi

exec flatpak run md.obsidian.Obsidian "$@"
