#!/usr/bin/env bash
# 8. Symlink global Git configuration (~/.gitconfig and ~/.gitignore_global).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

GIT_CONFIG_DIR="${GIT_CONFIG_DIR:-$DOTFILES_DIR/config/git}"
TARGET_HOME="${GIT_TARGET_HOME:-$HOME}"

log_step "8. Git 글로벌 설정 프리셋 심볼릭 링크"

link_file "$GIT_CONFIG_DIR/gitconfig" "$TARGET_HOME/.gitconfig"
link_file "$GIT_CONFIG_DIR/ignore" "$TARGET_HOME/.gitignore_global"
