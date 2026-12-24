#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LINKS_ONLY=false
[[ "${1:-}" == "--links" ]] && LINKS_ONLY=true

link_dotfiles() {
    echo "==> Linking configs into ~/.config..."
    mkdir -p "$HOME/.config"
    for dir in "$REPO_DIR/config"/*; do
        [[ -d "$dir" ]] || continue
        name="$(basename "$dir")"
        [[ "$name" == "xinit" || "$name" == "bash" ]] && continue
        if [[ -d "$HOME/.config/$name" && ! -L "$HOME/.config/$name" ]]; then
            rmdir "$HOME/.config/$name" 2>/dev/null || true
        fi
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

if [[ -f "$REPO_DIR/system/NetworkManager/99-dns.conf" ]]; then
    echo "==> Installing NetworkManager global DNS configuration..."
    sudo install -Dm644 "$REPO_DIR/system/NetworkManager/99-dns.conf" /etc/NetworkManager/conf.d/99-dns.conf
fi

echo "==> Configuring PipeWire (WirePlumber, PulseAudio, and ALSA)..."
sudo mkdir -p /etc/pipewire/pipewire.conf.d /etc/alsa/conf.d
if [[ -f /usr/share/examples/wireplumber/10-wireplumber.conf ]]; then
    sudo ln -sf /usr/share/examples/wireplumber/10-wireplumber.conf /etc/pipewire/pipewire.conf.d/10-wireplumber.conf
fi
if [[ -f /usr/share/examples/pipewire/20-pipewire-pulse.conf ]]; then
    sudo ln -sf /usr/share/examples/pipewire/20-pipewire-pulse.conf /etc/pipewire/pipewire.conf.d/20-pipewire-pulse.conf
fi
if [[ -f /usr/share/alsa/alsa.conf.d/50-pipewire.conf ]]; then
    sudo ln -sf /usr/share/alsa/alsa.conf.d/50-pipewire.conf /etc/alsa/conf.d/50-pipewire.conf
fi
if [[ -f /usr/share/alsa/alsa.conf.d/99-pipewire-default.conf ]]; then
    sudo ln -sf /usr/share/alsa/alsa.conf.d/99-pipewire-default.conf /etc/alsa/conf.d/99-pipewire-default.conf
fi

if [[ -e /var/service/touchegg ]]; then
    echo "==> Disabling obsolete touchegg service..."
    sudo rm -f /var/service/touchegg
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

if command -v uv >/dev/null 2>&1 && ! command -v rembg >/dev/null 2>&1 && [[ ! -x "$HOME/.local/bin/rembg" ]]; then
    echo "==> Installing rembg via uv..."
    uv tool install "rembg[cpu,cli]"
fi

link_dotfiles

if command -v emacs >/dev/null 2>&1; then
    EMACS_DIR="$HOME/.config/emacs"
    if [[ ! -d "$EMACS_DIR/.git" ]]; then
        echo "==> Cloning Doom Emacs into $EMACS_DIR..."
        git clone --depth 1 https://github.com/doomemacs/doomemacs "$EMACS_DIR"
    fi
    if [[ -f "$EMACS_DIR/.gitmodules" && ! -d "$EMACS_DIR/sources/doom+/modules" ]]; then
        echo "==> Initializing Doom Emacs submodules..."
        git -C "$EMACS_DIR" submodule update --init --depth 1
    fi
    if [[ ! -d "$EMACS_DIR/.local/straight" ]]; then
        echo "==> Installing Doom Emacs packages..."
        "$EMACS_DIR/bin/doom" --force install --no-config --env
    elif ! compgen -G "$EMACS_DIR/.local/etc/@/init.*.el" >/dev/null; then
        echo "==> Syncing Doom Emacs..."
        "$EMACS_DIR/bin/doom" --force sync -e
    fi
fi

echo "==> Adding $USER to docker/video/audio/input groups..."
sudo usermod -aG docker,video,audio,input "$USER"

echo "==> Done! Reboot (or switch to VT7) to log in via greetd."
