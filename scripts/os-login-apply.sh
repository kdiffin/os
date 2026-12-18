#!/usr/bin/env bash
# os-login-apply: Install and activate minimal greetd + tuigreet boot login on VT7.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
GREETD_SRC="$REPO_DIR/system/greetd/config.toml"
GREETD_DST="/etc/greetd/config.toml"

LOGIN_PKGS=(greetd tuigreet)

if [[ "${EUID}" -eq 0 ]]; then
    SUDO=()
else
    SUDO=(sudo)
fi

if [[ ! -f "$GREETD_SRC" ]]; then
    echo "error: missing $GREETD_SRC" >&2
    exit 1
fi

echo "==> Checking login packages (${LOGIN_PKGS[*]})..."
MISSING_PKGS=()
for pkg in "${LOGIN_PKGS[@]}"; do
    if ! xbps-query "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
    echo "==> Installing: ${MISSING_PKGS[*]}"
    "${SUDO[@]}" xbps-install -Sy "${MISSING_PKGS[@]}"
else
    echo "  all login packages already installed"
fi

echo "==> Installing greetd config ($GREETD_DST)..."
"${SUDO[@]}" install -Dm644 "$GREETD_SRC" "$GREETD_DST"

if id -u _greeter >/dev/null 2>&1; then
    "${SUDO[@]}" install -d -m 0755 -o _greeter -g _greeter /var/cache/tuigreet
fi

echo "==> Enabling runit service (greetd on VT7; TTY1-TTY6 stay available)..."
echo "  note: starting greetd may switch to VT7; press Ctrl+Alt+F1 to return to your current session."
if [[ -d /etc/sv/greetd && ! -e /var/service/greetd ]]; then
    "${SUDO[@]}" ln -s /etc/sv/greetd /var/service/greetd
    echo "  enabled greetd"
elif [[ -e /var/service/greetd ]]; then
    echo "  already enabled: greetd"
else
    echo "error: /etc/sv/greetd not found" >&2
    exit 1
fi

echo "==> Waiting for runit to register greetd..."
for _ in 1 2 3 4 5 6; do
    [[ -e /var/service/greetd/supervise/ok ]] && break
    sleep 1
done

echo ""
echo "==> Service status:"
"${SUDO[@]}" sv status /var/service/greetd || true

echo ""
echo "==> Done! greetd + tuigreet is active on VT7 (reboot for a clean boot login)."
