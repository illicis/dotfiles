#!/usr/bin/env bash
# 10. Symlink GnuPG configuration (~/.gnupg/gpg.conf, gpg-agent.conf) and enforce strict permissions.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

GNUPG_CONFIG_DIR="${GNUPG_CONFIG_DIR:-$DOTFILES_DIR/config/gnupg}"
TARGET_DIR="${GNUPG_TARGET_DIR:-$HOME/.gnupg}"

log_step "10. GPG 설정 프리셋 심볼릭 링크"

mkdir -p "$TARGET_DIR"
chmod 700 "$TARGET_DIR"

link_file "$GNUPG_CONFIG_DIR/gpg.conf" "$TARGET_DIR/gpg.conf"
link_file "$GNUPG_CONFIG_DIR/gpg-agent.conf" "$TARGET_DIR/gpg-agent.conf"

# GnuPG requires strict permissions on config files and private key directories
chmod 600 "$GNUPG_CONFIG_DIR/gpg.conf" "$GNUPG_CONFIG_DIR/gpg-agent.conf"
if [[ -d "$TARGET_DIR/private-keys-v1.d" ]]; then
  chmod 700 "$TARGET_DIR/private-keys-v1.d"
  find "$TARGET_DIR/private-keys-v1.d" -type f -exec chmod 600 {} +
fi

# Reload gpg-agent so updated gpg-agent.conf takes effect immediately
init_brew_env || true
if command -v gpgconf >/dev/null 2>&1; then
  GNUPGHOME="$TARGET_DIR" gpgconf --kill gpg-agent >/dev/null 2>&1 || true
  log_info "gpg-agent를 재시작했습니다."
fi
