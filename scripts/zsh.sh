#!/usr/bin/env bash
# 6. Symlink Zsh configuration presets (~/.zprofile, ~/.zshrc, and ~/.zsh_aliases).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ZSH_CONFIG_DIR="${ZSH_CONFIG_DIR:-$DOTFILES_DIR/config/zsh}"
TARGET_HOME="${ZSH_TARGET_HOME:-$HOME}"

log_step "6. Zsh 설정 프리셋 심볼릭 링크"

link_file "$ZSH_CONFIG_DIR/zprofile" "$TARGET_HOME/.zprofile"
link_file "$ZSH_CONFIG_DIR/zshrc" "$TARGET_HOME/.zshrc"
link_file "$ZSH_CONFIG_DIR/zsh_aliases" "$TARGET_HOME/.zsh_aliases"
