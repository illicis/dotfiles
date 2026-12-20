#!/usr/bin/env bash
# 1. Install Homebrew (if not already installed) and configure shell PATH.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

log_step "1. Homebrew 설치 확인"

if init_brew_env; then
  log_success "Homebrew가 이미 설치되어 있습니다: $(command -v brew)"
else
  log_info "Homebrew를 설치합니다..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  if ! init_brew_env; then
    log_error "Homebrew 설치 후 brew 바이너리를 찾을 수 없습니다."
    exit 1
  fi
  log_success "Homebrew 설치 완료: $(command -v brew)"
fi

# Ensure Homebrew shellenv is persisted in ~/.zprofile for future login shells
BREW_BIN="$(detect_brew_bin)"
SHELLENV_LINE="eval \"\$($BREW_BIN shellenv)\""
ZPROFILE="$HOME/.zprofile"

if [[ "${SKIP_ZPROFILE_UPDATE:-false}" == true ]]; then
  log_info "$ZPROFILE 설정은 Zsh 심볼릭 링크 단계에서 처리됩니다."
elif [[ -L "$ZPROFILE" ]]; then
  log_info "$ZPROFILE 이(가) 심볼릭 링크로 관리되고 있어 직접 수정하지 않습니다."
elif [[ ! -f "$ZPROFILE" ]] || ! grep -Fq "$BREW_BIN shellenv" "$ZPROFILE"; then
  log_info "$ZPROFILE 에 Homebrew PATH 설정을 추가합니다."
  {
    printf '\n# Homebrew\n'
    printf '%s\n' "$SHELLENV_LINE"
  } >> "$ZPROFILE"
  log_success "$ZPROFILE 업데이트 완료"
else
  log_info "$ZPROFILE 에 Homebrew 설정이 이미 존재합니다."
fi
