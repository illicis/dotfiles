#!/usr/bin/env bash
# 11. Symlink Antigravity CLI and Antigravity IDE settings.json presets.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

CLI_SRC_FILE="${ANTIGRAVITY_CLI_SETTINGS_SRC:-$DOTFILES_DIR/config/antigravity/cli-settings.json}"
CLI_TARGET_DIR="${ANTIGRAVITY_CLI_DIR:-$HOME/.gemini/antigravity-cli}"

IDE_SRC_FILE="${ANTIGRAVITY_IDE_SETTINGS_SRC:-$DOTFILES_DIR/config/antigravity/ide-settings.json}"
IDE_TARGET_DIR="${ANTIGRAVITY_IDE_USER_DIR:-$HOME/Library/Application Support/Antigravity IDE/User}"

log_step "11. Antigravity 설정 프리셋 심볼릭 링크 (CLI / IDE)"

link_file "$CLI_SRC_FILE" "$CLI_TARGET_DIR/settings.json"
link_file "$IDE_SRC_FILE" "$IDE_TARGET_DIR/settings.json"
