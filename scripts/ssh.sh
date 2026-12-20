#!/usr/bin/env bash
# 9. Symlink SSH config preset (~/.ssh/config) and enforce strict permissions.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

SRC_FILE="${SSH_CONFIG_SRC:-$DOTFILES_DIR/config/ssh/config}"
TARGET_DIR="${SSH_TARGET_DIR:-$HOME/.ssh}"
TARGET_FILE="$TARGET_DIR/config"

log_step "9. SSH 설정 프리셋 심볼릭 링크"

mkdir -p "$TARGET_DIR"
chmod 700 "$TARGET_DIR"

link_file "$SRC_FILE" "$TARGET_FILE"

# OpenSSH requires strict permissions on the config file target
chmod 600 "$SRC_FILE"
