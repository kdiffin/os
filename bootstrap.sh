#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Installing Void packages..."
PKGS=$(grep -vE '^\s*(#|$)' "$REPO_DIR/packages/xbps.txt")
sudo xbps-install -Sy $PKGS

echo "==> Disabling conflicting network services (dhcpcd/wpa_supplicant)..."
sudo rm -f /var/service/dhcpcd /var/service/wpa_supplicant

echo "==> Enabling runit services..."
while IFS= read -r svc; do
    [[ -z "$svc" || "$svc" =~ ^# ]] && continue
    if [[ -d "/etc/sv/$svc" && ! -e "/var/service/$svc" ]]; then
        sudo ln -s "/etc/sv/$svc" "/var/service/$svc"
        echo "  enabled $svc"
    fi
done < "$REPO_DIR/runit/services.txt"

echo "==> Installing Obsidian via Flatpak..."
flatpak --user remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak --user install -y flathub md.obsidian.Obsidian

echo "==> Linking configs into ~/.config..."
mkdir -p "$HOME/.config"
for dir in "$REPO_DIR/config"/*; do
    name="$(basename "$dir")"
    [[ "$name" == "xinit" ]] && continue
    ln -sfn "$dir" "$HOME/.config/$name"
    echo "  linked ~/.config/$name"
done

ln -sfn "$REPO_DIR/config/xinit/.xinitrc" "$HOME/.xinitrc"
echo "  linked ~/.xinitrc"

echo "==> Restoring rclone.conf if present in private/..."
if [[ -f "$REPO_DIR/private/rclone.conf" ]]; then
    mkdir -p "$HOME/.config/rclone"
    ln -sfn "$REPO_DIR/private/rclone.conf" "$HOME/.config/rclone/rclone.conf"
    echo "  linked ~/.config/rclone/rclone.conf"
fi

echo "==> Adding $USER to docker/video/audio/input groups..."
sudo usermod -aG docker,video,audio,input "$USER"

echo "==> Done! Log out/in (for groups) and run 'startx' to launch i3."
