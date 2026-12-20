#!/usr/bin/env bash
# 5. Install Oh My Zsh unattended without overwriting ~/.zshrc.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

OMZ_DIR="${ZSH:-$HOME/.oh-my-zsh}"

log_step "5. Oh My Zsh 설치 확인"

if [[ -f "$OMZ_DIR/oh-my-zsh.sh" ]]; then
  log_success "Oh My Zsh가 이미 설치되어 있습니다: $OMZ_DIR"
  exit 0
fi

if [[ -d "$OMZ_DIR" ]]; then
  log_warn "불완전한 Oh My Zsh 디렉터리가 존재합니다: $OMZ_DIR (제거 후 다시 실행하세요)"
  exit 1
fi

# Ensure git and curl are available before running the installer
init_brew_env || true
for cmd in git curl; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    log_error "Oh My Zsh 설치에 필요한 명령어를 찾을 수 없습니다: $cmd"
    exit 1
  fi
done

log_info "Oh My Zsh를 설치합니다 ($OMZ_DIR)..."
ZSH="$OMZ_DIR" RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
  sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

log_success "Oh My Zsh 설치 완료: $OMZ_DIR"
