#!/usr/bin/env bash
# 3. Install Mac App Store applications via mas CLI and Brewfile.mas.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

MAS_BREWFILE="${MAS_BREWFILE:-$DOTFILES_DIR/Brewfile.mas}"
NO_UPGRADE=false
if [[ -n "${HOMEBREW_BUNDLE_NO_UPGRADE:-}" ]]; then
  NO_UPGRADE=true
fi

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-upgrade)
      NO_UPGRADE=true
      shift
      ;;
    *)
      log_error "알 수 없는 옵션입니다: $1"
      exit 1
      ;;
  esac
done

log_step "3. Mac App Store 앱 설치 (mas)"

if ! init_brew_env; then
  log_error "Homebrew가 설치되어 있지 않습니다. 먼저 scripts/homebrew.sh를 실행하세요."
  exit 1
fi

if [[ ! -f "$MAS_BREWFILE" ]]; then
  log_error "Brewfile.mas를 찾을 수 없습니다: $MAS_BREWFILE"
  exit 1
fi

if ! grep -Eq '^[[:space:]]*mas[[:space:]]+' "$MAS_BREWFILE"; then
  log_info "설치할 Mac App Store 앱이 없습니다. $MAS_BREWFILE 에 앱을 추가하거나 주석을 해제하세요."
  exit 0
fi

if ! command -v mas >/dev/null 2>&1; then
  log_info "mas CLI가 설치되어 있지 않아 먼저 설치합니다..."
  brew install mas
fi

log_info "App Store 앱에 Apple 계정으로 로그인되어 있어야 설치가 정상 진행됩니다."
BUNDLE_ARGS=(--file="$MAS_BREWFILE")
if [[ "$NO_UPGRADE" == true ]]; then
  BUNDLE_ARGS+=(--no-upgrade)
  log_info "Brewfile.mas 기반으로 미설치 Mac App Store 앱만 설치합니다 (--no-upgrade): $MAS_BREWFILE"
else
  log_info "Brewfile.mas 기반으로 Mac App Store 앱을 설치합니다: $MAS_BREWFILE"
fi
brew bundle install "${BUNDLE_ARGS[@]}"

log_success "Mac App Store 앱 설치 완료"
