#!/usr/bin/env bash
# 7. Symlink Vim (~/.vimrc) and Neovim (~/.config/nvim/init.vim) presets.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

VIM_SRC_FILE="${VIMRC_SRC:-$DOTFILES_DIR/config/vim/vimrc}"
NVIM_SRC_FILE="${NVIM_INIT_SRC:-$DOTFILES_DIR/config/nvim/init.vim}"
TARGET_HOME="${VIM_TARGET_HOME:-$HOME}"

log_step "7. Vim / Neovim 설정 프리셋 심볼릭 링크"

link_file "$VIM_SRC_FILE" "$TARGET_HOME/.vimrc"
link_file "$NVIM_SRC_FILE" "$TARGET_HOME/.config/nvim/init.vim"
