#!/usr/bin/env bash
# os-power-apply: Install and activate minimal power, thermal, and zram settings.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
TLP_SRC="$REPO_DIR/system/tlp/99-void-minimal.conf"
TLP_DST="/etc/tlp.d/99-void-minimal.conf"

POWER_PKGS=(tlp thermald zramen powertop intel-media-driver xset)
POWER_SVCS=(tlp thermald zramen)

if [[ "${EUID}" -eq 0 ]]; then
    SUDO=()
else
    SUDO=(sudo)
fi

echo "==> Checking power packages..."
MISSING_PKGS=()
for pkg in "${POWER_PKGS[@]}"; do
    if ! xbps-query "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
    echo "==> Installing: ${MISSING_PKGS[*]}"
    "${SUDO[@]}" xbps-install -Sy "${MISSING_PKGS[@]}"
else
    echo "  all power packages already installed"
fi

echo "==> Removing conflicting dhcpcd/wpa_supplicant services..."
"${SUDO[@]}" rm -f /var/service/dhcpcd /var/service/dhcpcd-* /var/service/wpa_supplicant

echo "==> Installing TLP drop-in ($TLP_DST)..."
"${SUDO[@]}" install -Dm644 "$TLP_SRC" "$TLP_DST"

echo "==> Enabling runit services (${POWER_SVCS[*]})..."
for svc in "${POWER_SVCS[@]}"; do
    if [[ -d "/etc/sv/$svc" && ! -e "/var/service/$svc" ]]; then
        "${SUDO[@]}" ln -s "/etc/sv/$svc" "/var/service/$svc"
        echo "  enabled $svc"
    elif [[ -e "/var/service/$svc" ]]; then
        echo "  already enabled: $svc"
    else
        echo "  warning: /etc/sv/$svc not found" >&2
    fi
done

echo "==> Waiting for runit to register new services..."
for _ in 1 2 3 4 5 6; do
    ready=true
    for svc in "${POWER_SVCS[@]}"; do
        [[ -e "/var/service/$svc/supervise/ok" ]] || ready=false
    done
    [[ "$ready" == true ]] && break
    sleep 1
done

echo "==> Applying TLP settings now..."
"${SUDO[@]}" tlp start

echo ""
echo "==> Service status:"
"${SUDO[@]}" sv status /var/service/tlp /var/service/thermald /var/service/zramen || true

echo ""
echo "==> Swap status:"
swapon --show || true

echo ""
echo "==> TLP summary:"
"${SUDO[@]}" tlp-stat -s || true

echo ""
echo "==> Live battery draw:"
if [[ -r /sys/class/power_supply/BAT0/power_now ]]; then
    power_uw="$(cat /sys/class/power_supply/BAT0/power_now)"
    status="$(cat /sys/class/power_supply/BAT0/status 2>/dev/null || echo unknown)"
    cap="$(cat /sys/class/power_supply/BAT0/capacity 2>/dev/null || echo '?')"
    awk -v uw="$power_uw" -v st="$status" -v c="$cap" \
        'BEGIN { printf "  BAT0: %s, %s%%, %.2f W\n", st, c, uw / 1000000.0 }'
else
    echo "  BAT0 power_now not available"
fi
