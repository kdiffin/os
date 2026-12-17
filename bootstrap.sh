#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINKS_ONLY=false
[[ "${1:-}" == "--links" ]] && LINKS_ONLY=true

link_dotfiles() {
    echo "==> Linking configs into ~/.config..."
    mkdir -p "$HOME/.config"
    for dir in "$REPO_DIR/config"/*; do
        name="$(basename "$dir")"
        [[ "$name" == "xinit" || "$name" == "bash" ]] && continue
        ln -sfn "$dir" "$HOME/.config/$name"
        echo "  linked ~/.config/$name"
    done

    ln -sfn "$REPO_DIR/config/xinit/.xinitrc" "$HOME/.xinitrc"
    echo "  linked ~/.xinitrc"

    ln -sfn "$REPO_DIR/config/bash/.bashrc" "$HOME/.bashrc"
    echo "  linked ~/.bashrc"

    ln -sfn "$REPO_DIR/config/bash/.bash_profile" "$HOME/.bash_profile"
    echo "  linked ~/.bash_profile"

    if [[ -f "$REPO_DIR/private/rclone.conf" ]]; then
        mkdir -p "$HOME/.config/rclone"
        ln -sfn "$REPO_DIR/private/rclone.conf" "$HOME/.config/rclone/rclone.conf"
        echo "  linked ~/.config/rclone/rclone.conf"
    fi
}

if [[ "$LINKS_ONLY" == true ]]; then
    link_dotfiles
    echo "==> Dotfiles linked."
    exit 0
fi

echo "==> Installing Void packages..."
PKGS=$(grep -vE '^\s*(#|$)' "$REPO_DIR/packages/xbps.txt")
sudo xbps-install -Sy $PKGS

echo "==> Disabling conflicting network services (dhcpcd/wpa_supplicant)..."
sudo rm -f /var/service/dhcpcd /var/service/dhcpcd-* /var/service/wpa_supplicant

if [[ -f "$REPO_DIR/system/tlp/99-void-minimal.conf" ]]; then
    echo "==> Installing TLP configuration..."
    sudo install -Dm644 "$REPO_DIR/system/tlp/99-void-minimal.conf" /etc/tlp.d/99-void-minimal.conf
fi

if [[ -f "$REPO_DIR/system/xorg/30-touchpad.conf" ]]; then
    echo "==> Installing Xorg touchpad configuration..."
    sudo install -Dm644 "$REPO_DIR/system/xorg/30-touchpad.conf" /etc/X11/xorg.conf.d/30-touchpad.conf
fi

if [[ -f "$REPO_DIR/system/greetd/config.toml" ]]; then
    echo "==> Installing greetd configuration..."
    sudo install -Dm644 "$REPO_DIR/system/greetd/config.toml" /etc/greetd/config.toml
fi

# Void's default iptables/finish flushes Docker's DOCKER-FORWARD chains every 1s
# when /etc/iptables/iptables.rules does not exist.
if [[ ! -f /etc/iptables/iptables.rules ]]; then
    echo "==> Disabling empty iptables/ip6tables services (prevents Docker flush loop)..."
    sudo rm -f /var/service/iptables /var/service/ip6tables
fi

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

link_dotfiles

echo "==> Adding $USER to docker/video/audio/input groups..."
sudo usermod -aG docker,video,audio,input "$USER"

echo "==> Done! Reboot (or switch to VT7) to log in via greetd."
