#!/usr/bin/env bash
# os-emacs-apply: Install native Wayland GUI Emacs (emacs-pgtk + libvterm-devel) and sync Doom Emacs.
set -euo pipefail

if [[ "${EUID}" -eq 0 ]]; then
    echo "error: run 'os apply emacs' as your normal user (it invokes sudo only for xbps-install)" >&2
    exit 1
fi

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"
EMACS_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/emacs"
EMACS_PKGS=(emacs-pgtk libvterm-devel)

echo "==> Checking Emacs packages (${EMACS_PKGS[*]})..."
MISSING_PKGS=()
for pkg in "${EMACS_PKGS[@]}"; do
    if ! xbps-query "$pkg" >/dev/null 2>&1; then
        MISSING_PKGS+=("$pkg")
    fi
done

if [[ ${#MISSING_PKGS[@]} -gt 0 ]]; then
    if xbps-query emacs-gtk3 >/dev/null 2>&1 && ! xbps-query emacs-pgtk >/dev/null 2>&1; then
        echo "==> Replacing emacs-gtk3 with native Wayland emacs-pgtk..."
    fi
    echo "==> Installing: ${MISSING_PKGS[*]}"
    # emacs-pgtk declares replaces="emacs>=0" and provides="emacs", so xbps-install
    # atomically replaces emacs-gtk3 when present.
    sudo xbps-install -Sy "${MISSING_PKGS[@]}"
else
    echo "  all Emacs packages already installed"
fi

echo "==> Refreshing dotfile symlinks..."
"$REPO_DIR/bootstrap.sh" --links

if [[ ! -d "$EMACS_DIR/.git" ]]; then
    echo "==> Cloning Doom Emacs into $EMACS_DIR..."
    git clone --depth 1 https://github.com/doomemacs/doomemacs "$EMACS_DIR"
fi

if [[ ! -d "$EMACS_DIR/sources/doom+/modules" ]]; then
    echo "==> Initializing Doom modules submodule..."
    git -C "$EMACS_DIR" submodule update --init --depth 1
fi

# Clean up any straight repo left without a valid HEAD by an interrupted clone.
if [[ -d "$EMACS_DIR/.local/straight/repos" ]]; then
    for repo in "$EMACS_DIR/.local/straight/repos"/*/; do
        [[ -d "$repo" ]] || continue
        if ! git -C "$repo" rev-parse HEAD >/dev/null 2>&1; then
            echo "==> Removing incomplete straight repo: $(basename "$repo")"
            rm -rf "$repo"
        fi
    done
fi

export PATH="$EMACS_DIR/bin:$HOME/os/bin:$HOME/.local/bin:$PATH"

if [[ ! -d "$EMACS_DIR/.local/straight" ]]; then
    echo "==> Running initial Doom Emacs install (downloads and builds packages)..."
    "$EMACS_DIR/bin/doom" --force install --no-config --env
else
    echo "==> Syncing Doom Emacs..."
    "$EMACS_DIR/bin/doom" --force sync --env
fi

echo "==> Verifying Doom profile and Void themes..."
emacs --batch \
    --eval "(add-to-list 'custom-theme-load-path \"$HOME/.config/doom/themes\")" \
    --eval "(load-theme 'void-dark t)" \
    --eval "(load-theme 'void-light t)" \
    --eval '(princ (format "Emacs %s | themes OK (void-dark, void-light)\n" emacs-version))'

if ! compgen -G "$EMACS_DIR/.local/etc/@/init.*.el" >/dev/null; then
    echo "error: Doom profile init file missing under $EMACS_DIR/.local/etc/@/" >&2
    exit 1
fi

echo ""
echo "==> Done! Launch GUI Doom Emacs with:"
echo "  emacs &"
echo "  (or via launcher: Mod+d -> emacs)"
echo ""
echo "Quick keys: SPC . (files), SPC / (rg search), SPC b b (buffers),"
echo "            SPC g g (magit), SPC o t (vterm), SPC o e (eshell)."
