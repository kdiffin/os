#!/usr/bin/env bash
# os-reconcile: Verify symlinks, detect config/package/service drift, and sync ~/os to git.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="${OS_REPO_DIR:-$(cd "$SCRIPTS_DIR/.." && pwd)}"
MODE="status"
DO_PUSH=false
INTERVAL=300

usage() {
    cat <<'EOF'
Usage: os reconcile [OPTIONS]

Check dotfile symlinks, runit services, xbps packages, and ~/os git status.

Options:
  --status           Check symlinks, package/service drift, and git status (default)
  --sync             Repair broken symlinks and commit pending changes in ~/os
  --push             Push after committing (implies --sync)
  --watch [SECS]     Run --sync in a loop every SECS seconds (default: 300)
  -h, --help         Show this help

Behavior:
  - Package and service checks are warn-only; --sync never auto-edits
    packages/xbps.txt or runit/services.txt.
  - Reports missing packages (in packages/xbps.txt but not installed) and
    untracked manual packages (from xbps-query -m not in packages/xbps.txt).
  - --sync runs bootstrap.sh --links to fix symlink drift and commits changes
    in ~/os (blocking private/, .env, *.key, *.pem, and rclone.conf).
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --status) MODE="status"; shift ;;
        --sync)   MODE="sync"; shift ;;
        --push)   MODE="sync"; DO_PUSH=true; shift ;;
        --watch)
            MODE="watch"
            if [[ "${2:-}" =~ ^[0-9]+$ ]]; then
                INTERVAL="$2"
                shift 2
            else
                shift
            fi
            ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $1" >&2; usage; exit 1 ;;
    esac
done

check_links() {
    local fix="$1"
    local missing=()

    for dir in "$REPO_DIR/config"/*; do
        [[ -d "$dir" ]] || continue
        local name
        name="$(basename "$dir")"
        [[ "$name" == "xinit" || "$name" == "bash" ]] && continue
        local target="$HOME/.config/$name"
        if [[ ! -L "$target" || "$(readlink -f "$target")" != "$(readlink -f "$dir")" ]]; then
            missing+=("$target")
        fi
    done

    for pair in \
        "$HOME/.xinitrc:$REPO_DIR/config/xinit/.xinitrc" \
        "$HOME/.bashrc:$REPO_DIR/config/bash/.bashrc" \
        "$HOME/.bash_profile:$REPO_DIR/config/bash/.bash_profile"; do
        local src="${pair%%:*}"
        local dst="${pair#*:}"
        if [[ ! -L "$src" || "$(readlink -f "$src")" != "$(readlink -f "$dst")" ]]; then
            missing+=("$src")
        fi
    done

    if [[ ${#missing[@]} -gt 0 ]]; then
        echo "[links] drift detected: ${missing[*]}"
        if [[ "$fix" == "true" ]]; then
            "$REPO_DIR/bootstrap.sh" --links
        fi
    else
        echo "[links] ok"
    fi
}

check_drift() {
    # Services enabled in /var/service not listed in runit/services.txt
    if [[ -d /var/service && -f "$REPO_DIR/runit/services.txt" ]]; then
        local extra_svcs=()
        for s in /var/service/*; do
            local name
            name="$(basename "$s")"
            case "$name" in
                agetty-*|udevd|uuidd|iptables|ip6tables|dhcpcd*) continue ;;
            esac
            if ! grep -qxF "$name" "$REPO_DIR/runit/services.txt"; then
                extra_svcs+=("$name")
            fi
        done
        if [[ ${#extra_svcs[@]} -gt 0 ]]; then
            echo "[runit] enabled but not in runit/services.txt: ${extra_svcs[*]}"
        else
            echo "[runit] ok"
        fi
    fi

    # Packages listed in packages/xbps.txt not installed, or manual packages not tracked
    if command -v xbps-query >/dev/null 2>&1 && [[ -f "$REPO_DIR/packages/xbps.txt" ]]; then
        local missing_pkgs=()
        local untracked_pkgs=()
        while IFS= read -r pkg; do
            [[ -z "$pkg" || "$pkg" =~ ^# ]] && continue
            if ! xbps-query "$pkg" >/dev/null 2>&1; then
                # Handle Void's p7zip -> 7zip transition cleanly
                [[ "$pkg" == "p7zip" ]] && xbps-query 7zip >/dev/null 2>&1 && continue
                missing_pkgs+=("$pkg")
            fi
        done < "$REPO_DIR/packages/xbps.txt"

        if command -v xbps-uhelper >/dev/null 2>&1; then
            while IFS= read -r pkgver; do
                [[ -z "$pkgver" ]] && continue
                local name
                name="$(xbps-uhelper getpkgname "$pkgver")"
                case "$name" in
                    base-system|grub-x86_64-efi) continue ;;
                    7zip)
                        if grep -qxF "p7zip" "$REPO_DIR/packages/xbps.txt"; then
                            continue
                        fi
                        ;;
                esac
                if ! grep -qxF "$name" "$REPO_DIR/packages/xbps.txt"; then
                    untracked_pkgs+=("$name")
                fi
            done < <(xbps-query -m)
        fi

        if [[ ${#missing_pkgs[@]} -eq 0 && ${#untracked_pkgs[@]} -eq 0 ]]; then
            echo "[xbps] ok"
        else
            if [[ ${#missing_pkgs[@]} -gt 0 ]]; then
                echo "[xbps] in packages/xbps.txt but not installed: ${missing_pkgs[*]}"
            fi
            if [[ ${#untracked_pkgs[@]} -gt 0 ]]; then
                echo "[xbps] untracked: ${untracked_pkgs[*]}"
            fi
        fi
    fi
}

reconcile_once() {
    local do_commit="$1"
    echo "=== os-reconcile ($(date '+%Y-%m-%d %H:%M:%S')) ==="
    check_links "$do_commit"
    check_drift

    local changes
    changes="$(git -C "$REPO_DIR" status --porcelain)"
    if [[ -z "$changes" ]]; then
        echo "[git] clean"
        return 0
    fi

    echo "[git] pending changes:"
    echo "$changes"

    if [[ "$do_commit" != "true" ]]; then
        return 0
    fi

    # Safety guard: refuse if anything under private/ is staged
    git -C "$REPO_DIR" add -A
    if git -C "$REPO_DIR" diff --cached --name-only | grep -qE '^(private/|\.env|.*\.key$|.*\.pem$|rclone\.conf$)'; then
        git -C "$REPO_DIR" reset
        echo "[git] ABORT: secret or private file matched staging guard" >&2
        return 1
    fi

    local summary
    summary="$(git -C "$REPO_DIR" diff --cached --name-only | head -n 4 | tr '\n' ' ' | sed 's/ $//')"
    git -C "$REPO_DIR" commit -m "reconcile: sync dotfiles (${summary})"
    echo "[git] committed"

    if [[ "$DO_PUSH" == "true" ]]; then
        git -C "$REPO_DIR" push && echo "[git] pushed" || echo "[git] push failed (check auth/network)" >&2
    fi
}

case "$MODE" in
    status)
        reconcile_once false
        ;;
    sync)
        reconcile_once true
        ;;
    watch)
        echo "Watching $REPO_DIR every ${INTERVAL}s (Ctrl+C to stop)..."
        while true; do
            reconcile_once true || true
            sleep "$INTERVAL"
        done
        ;;
esac
