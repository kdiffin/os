#!/usr/bin/env bash
# os-map: Launch the Go static Void OS dependency map web app.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="${OS_REPO_DIR:-$(cd "$SCRIPTS_DIR/.." && pwd)}"
ADDR="${1:-127.0.0.1:8080}"

exec go -C "$REPO_DIR/web" run . -addr "$ADDR" -repo "$REPO_DIR"
