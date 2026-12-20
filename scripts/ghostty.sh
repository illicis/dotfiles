#!/usr/bin/env bash
# 12. Symlink Ghostty terminal configuration preset (~/.config/ghostty/config).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

SRC_FILE="${GHOSTTY_CONFIG_SRC:-$DOTFILES_DIR/config/ghostty/config}"
TARGET_DIR="${GHOSTTY_CONFIG_DIR:-$HOME/.config/ghostty}"

log_step "12. Ghostty 설정 프리셋 심볼릭 링크"

link_file "$SRC_FILE" "$TARGET_DIR/config"
