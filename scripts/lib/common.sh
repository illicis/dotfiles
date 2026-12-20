#!/usr/bin/env bash
# Shared logging and environment helpers for dotfiles scripts.

if [[ -n "${DOTFILES_COMMON_LOADED:-}" ]]; then
  return 0
fi
readonly DOTFILES_COMMON_LOADED=1

set -euo pipefail

# Colors (disabled if stdout is not a TTY)
if [[ -t 1 ]]; then
  readonly COLOR_BLUE='\033[0;34m'
  readonly COLOR_GREEN='\033[0;32m'
  readonly COLOR_YELLOW='\033[0;33m'
  readonly COLOR_RED='\033[0;31m'
  readonly COLOR_BOLD='\033[1m'
  readonly COLOR_RESET='\033[0m'
else
  readonly COLOR_BLUE=''
  readonly COLOR_GREEN=''
  readonly COLOR_YELLOW=''
  readonly COLOR_RED=''
  readonly COLOR_BOLD=''
  readonly COLOR_RESET=''
fi

log_step() {
  printf "\n${COLOR_BOLD}${COLOR_BLUE}==> %s${COLOR_RESET}\n" "$1"
}

log_info() {
  printf "${COLOR_BLUE}[INFO]${COLOR_RESET} %s\n" "$1"
}

log_success() {
  printf "${COLOR_GREEN}[OK]${COLOR_RESET} %s\n" "$1"
}

log_warn() {
  printf "${COLOR_YELLOW}[WARN]${COLOR_RESET} %s\n" "$1"
}

log_error() {
  printf "${COLOR_RED}[ERROR]${COLOR_RESET} %s\n" "$1" >&2
}

ensure_macos() {
  if [[ "$(uname -s)" != "Darwin" ]]; then
    log_error "This script is intended for macOS only."
    exit 1
  fi
}

# Detect Homebrew binary path (Apple Silicon or Intel) and load shellenv.
detect_brew_bin() {
  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    echo "/opt/homebrew/bin/brew"
  elif [[ -x "/usr/local/bin/brew" ]]; then
    echo "/usr/local/bin/brew"
  elif command -v brew >/dev/null 2>&1; then
    command -v brew
  else
    return 1
  fi
}

init_brew_env() {
  local brew_bin
  if brew_bin="$(detect_brew_bin)"; then
    eval "$("$brew_bin" shellenv)"
    return 0
  fi
  return 1
}

SUDO_KEEPALIVE_PID=""

cleanup_sudo_keepalive() {
  if [[ -n "${SUDO_KEEPALIVE_PID:-}" ]]; then
    kill "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    wait "$SUDO_KEEPALIVE_PID" 2>/dev/null || true
    SUDO_KEEPALIVE_PID=""
  fi
}

# Prompt for sudo once and refresh the credential timestamp until the script exits.
ensure_sudo_keepalive() {
  if [[ "${DOTFILES_SUDO_KEEPALIVE_ACTIVE:-}" == "1" ]]; then
    return 0
  fi

  log_info "관리자 권한(sudo)이 필요한 설치를 위해 비밀번호를 확인합니다..."
  sudo -v

  local parent_pid="$$"
  (
    trap 'kill "${sleep_pid:-}" 2>/dev/null || true; exit 0' TERM INT
    while true; do
      sleep 60 &
      sleep_pid=$!
      wait "$sleep_pid" 2>/dev/null || true
      kill -0 "$parent_pid" 2>/dev/null || exit 0
      sudo -n true 2>/dev/null || exit 0
    done
  ) </dev/null >/dev/null 2>&1 &

  SUDO_KEEPALIVE_PID=$!
  export DOTFILES_SUDO_KEEPALIVE_ACTIVE=1
  trap cleanup_sudo_keepalive EXIT
}

# Create an idempotent symlink, backing up any existing file or different symlink.
link_file() {
  local src="$1"
  local dest="$2"

  if [[ ! -e "$src" ]]; then
    log_error "원본 파일을 찾을 수 없습니다: $src"
    return 1
  fi

  # Resolve source to an absolute path so relative inputs never create broken symlinks
  local src_dir src_base
  src_dir="$(cd "$(dirname "$src")" && pwd)"
  src_base="$(basename "$src")"
  src="$src_dir/$src_base"

  mkdir -p "$(dirname "$dest")"

  if [[ -L "$dest" ]] && [[ "$(readlink "$dest")" == "$src" ]]; then
    log_success "이미 올바른 심볼릭 링크가 연결되어 있습니다: $dest -> $src"
    return 0
  fi

  if [[ -e "$dest" || -L "$dest" ]]; then
    local backup="${dest}.backup.$(date +%Y%m%d%H%M%S)"
    if [[ -e "$backup" || -L "$backup" ]]; then
      backup="${backup}.$$"
    fi
    log_warn "기존 파일을 백업합니다: $dest -> $backup"
    mv "$dest" "$backup"
  fi

  ln -s "$src" "$dest"
  log_success "심볼릭 링크 생성 완료: $dest -> $src"
}
