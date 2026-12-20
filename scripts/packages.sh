#!/usr/bin/env bash
# 2. Install packages declaratively via Homebrew Bundle (Brewfile).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

BREWFILE="${BREWFILE:-$DOTFILES_DIR/Brewfile}"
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

log_step "2. Homebrew 패키지 일괄 설치"

if ! init_brew_env; then
  log_error "Homebrew가 설치되어 있지 않습니다. 먼저 scripts/homebrew.sh를 실행하세요."
  exit 1
fi

if [[ ! -f "$BREWFILE" ]]; then
  log_error "Brewfile을 찾을 수 없습니다: $BREWFILE"
  exit 1
fi

# Keep sudo credentials alive for .pkg casks that invoke installer with root privileges
ensure_sudo_keepalive

log_info "Homebrew 업데이트 중..."
brew update

BUNDLE_ARGS=(--file="$BREWFILE")
if [[ "$NO_UPGRADE" == true ]]; then
  BUNDLE_ARGS+=(--no-upgrade)
  log_info "Brewfile 기반으로 미설치 패키지만 설치합니다 (--no-upgrade): $BREWFILE"
else
  log_info "Brewfile 기반으로 패키지를 설치/업그레이드합니다: $BREWFILE"
fi
brew bundle install "${BUNDLE_ARGS[@]}"

log_success "모든 Homebrew 패키지 설치 완료"
