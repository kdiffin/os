#!/usr/bin/env bash
# os-sway-apply: Install Sway/Wayland, PipeWire, Bluetooth, portals, emoji, VA-API, and emacs-pgtk.
set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
    echo "error: run 'os apply sway' as your normal user (it invokes sudo only where needed)" >&2
    exit 1
fi

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"

SWAY_PKGS=(
    sway
    swaybg
    swaylock
    swayidle
    grim
    slurp
    wl-clipboard
    wl-clip-persist
    wmenu
    gammastep
    xorg-server-xwayland
    xdg-desktop-portal
    xdg-desktop-portal-wlr
    xdg-desktop-portal-gtk
    emacs-pgtk
    pipewire
    wireplumber
    alsa-pipewire
    bluez
    noto-fonts-emoji
    libva-utils
    fastfetch
)

echo "==> Checking Sway, Wayland, audio, Bluetooth, and Emacs packages..."
MISSING_PKGS=()
for pkg in "${SWAY_PKGS[@]}"; do
    if ! xbps-query "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

if xbps-query emacs-gtk3 >/dev/null 2>&1; then
    echo "  detected emacs-gtk3; will swap to emacs-pgtk (preserving ~/.config/emacs)"
fi

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
    echo "==> Installing packages: ${MISSING_PKGS[*]}"
    sudo xbps-install -Sy "${MISSING_PKGS[@]}"
else
    echo "  all packages already installed"
fi

echo ""
echo "==> Configuring PipeWire (WirePlumber, PulseAudio, and ALSA)..."
sudo mkdir -p /etc/pipewire/pipewire.conf.d /etc/alsa/conf.d

link_sys_conf() {
    local src="$1"
    local dst="$2"
    if [[ -f "$src" ]]; then
        sudo ln -sf "$src" "$dst"
        echo "  linked $dst -> $src"
    else
        echo "  warning: missing $src" >&2
    fi
}

link_sys_conf /usr/share/examples/wireplumber/10-wireplumber.conf /etc/pipewire/pipewire.conf.d/10-wireplumber.conf
link_sys_conf /usr/share/examples/pipewire/20-pipewire-pulse.conf /etc/pipewire/pipewire.conf.d/20-pipewire-pulse.conf
link_sys_conf /usr/share/alsa/alsa.conf.d/50-pipewire.conf /etc/alsa/conf.d/50-pipewire.conf
link_sys_conf /usr/share/alsa/alsa.conf.d/99-pipewire-default.conf /etc/alsa/conf.d/99-pipewire-default.conf

echo ""
echo "==> Updating runit services..."
if [[ -d /etc/sv/bluetoothd && ! -e /var/service/bluetoothd ]]; then
    sudo ln -s /etc/sv/bluetoothd /var/service/bluetoothd
    echo "  enabled /var/service/bluetoothd"
elif [[ -e /var/service/bluetoothd ]]; then
    echo "  /var/service/bluetoothd already enabled"
else
    echo "  warning: /etc/sv/bluetoothd not found" >&2
fi

if [[ -e /var/service/touchegg ]]; then
    sudo rm -f /var/service/touchegg
    echo "  disabled /var/service/touchegg"
fi

if [[ -e /var/service/iptables || -e /var/service/ip6tables ]]; then
    sudo rm -f /var/service/iptables /var/service/ip6tables
    echo "  removed /var/service/iptables and /var/service/ip6tables"
fi

echo ""
if [[ -f "$REPO_DIR/system/greetd/config.toml" ]]; then
    echo "==> Installing /etc/greetd/config.toml..."
    sudo install -Dm644 -o root -g root "$REPO_DIR/system/greetd/config.toml" /etc/greetd/config.toml
else
    echo "warning: $REPO_DIR/system/greetd/config.toml not found" >&2
fi

echo ""
if [[ -f "$REPO_DIR/system/tlp/99-void-minimal.conf" ]]; then
    echo "==> Installing /etc/tlp.d/99-void-minimal.conf..."
    sudo install -Dm644 -o root -g root "$REPO_DIR/system/tlp/99-void-minimal.conf" /etc/tlp.d/99-void-minimal.conf
    if command -v tlp >/dev/null 2>&1; then
        echo "==> Applying TLP profile..."
        sudo tlp start
    fi
else
    echo "warning: $REPO_DIR/system/tlp/99-void-minimal.conf not found" >&2
fi

echo ""
echo "==> Refreshing dotfile symlinks..."
"$REPO_DIR/bootstrap.sh" --links

echo ""
echo "==> Summary:"
echo "  Packages: Sway/Wayland stack, PipeWire+ALSA, bluez, portals, emoji, libva-utils, emacs-pgtk, fastfetch"
echo "  PipeWire: /etc/pipewire/pipewire.conf.d/{10-wireplumber,20-pipewire-pulse}.conf"
echo "  ALSA:     /etc/alsa/conf.d/{50-pipewire,99-pipewire-default}.conf"
echo "  Services: bluetoothd enabled; touchegg & iptables/ip6tables disabled"
echo "  Greetd:   /etc/greetd/config.toml installed"
echo "  TLP:      /etc/tlp.d/99-void-minimal.conf installed & applied"
echo "  Dotfiles: linked via bootstrap.sh --links"
echo ""
echo "==> Done! Reboot now and log in to Sway via tuigreet:"
echo "  sudo reboot"
