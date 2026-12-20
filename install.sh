#!/usr/bin/env bash
# Entry script for setting up a macOS environment.
# Steps:
#   1. Install Homebrew
#   2. Install packages via Brewfile
#   3. Install Mac App Store apps via mas (Brewfile.mas)
#   4. Apply macOS system preferences
#   5. Install Oh My Zsh
#   6. Symlink Zsh presets (~/.zprofile, ~/.zshrc, ~/.zsh_aliases)
#   7. Symlink Vim and Neovim presets (~/.vimrc, ~/.config/nvim/init.vim)
#   8. Symlink global Git presets (~/.gitconfig, ~/.gitignore_global)
#   9. Symlink SSH config preset (~/.ssh/config)
#   10. Symlink GPG config presets (~/.gnupg/gpg.conf, gpg-agent.conf)
#   11. Symlink Antigravity CLI and IDE settings presets
#   12. Symlink Ghostty config preset (~/.config/ghostty/config)

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$DOTFILES_DIR/scripts/lib/common.sh"

SKIP_HOMEBREW=false
SKIP_PACKAGES=false
SKIP_MAS=false
SKIP_MACOS=false
SKIP_OHMYZSH=false
SKIP_ZSH=false
SKIP_VIM=false
SKIP_GIT=false
SKIP_SSH=false
SKIP_GPG=false
SKIP_ANTIGRAVITY=false
SKIP_GHOSTTY=false
NO_UPGRADE=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

macOS dotfiles 초기 설정을 순차적으로 실행합니다.
  1. Homebrew 설치
  2. Brewfile 기반 패키지 일괄 설치
  3. mas CLI 기반 Mac App Store 앱 설치 (Brewfile.mas)
  4. macOS 환경 설정 스크립트 실행
  5. Oh My Zsh 설치
  6. Zsh 설정 프리셋 심볼릭 링크 (~/.zprofile, ~/.zshrc, ~/.zsh_aliases)
  7. Vim / Neovim 설정 프리셋 심볼릭 링크 (~/.vimrc, ~/.config/nvim/init.vim)
  8. Git 글로벌 설정 프리셋 심볼릭 링크 (~/.gitconfig, ~/.gitignore_global)
  9. SSH 설정 프리셋 심볼릭 링크 (~/.ssh/config)
  10. GPG 설정 프리셋 심볼릭 링크 (~/.gnupg/gpg.conf, gpg-agent.conf)
  11. Antigravity CLI / IDE settings.json 프리셋 심볼릭 링크
  12. Ghostty 설정 프리셋 심볼릭 링크 (~/.config/ghostty/config)

Options:
  --no-upgrade        이미 설치된 Brew/MAS 패키지는 업그레이드하지 않고 미설치 항목만 설치합니다.
  --skip-homebrew     Homebrew 설치 단계를 건너뜁니다.
  --skip-packages     Brew 패키지 설치 단계를 건너뜁니다.
  --skip-mas          Mac App Store 앱 설치 단계를 건너뜁니다.
  --skip-macos        macOS 환경 설정 단계를 건너뜁니다.
  --skip-ohmyzsh      Oh My Zsh 설치 단계를 건너뜁니다.
  --skip-zsh          Zsh 설정 링크 단계를 건너뜁니다.
  --skip-vim          Vim / Neovim 설정 링크 단계를 건너뜁니다.
  --skip-git          Git 설정 링크 단계를 건너뜁니다.
  --skip-ssh          SSH 설정 링크 단계를 건너뜁니다.
  --skip-gpg          GPG 설정 링크 단계를 건너뜁니다.
  --skip-antigravity  Antigravity 설정 링크 단계를 건너뜁니다.
  --skip-ghostty      Ghostty 설정 링크 단계를 건너뜁니다.
  -h, --help          이 도움말을 출력합니다.
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --no-upgrade)
        NO_UPGRADE=true
        shift
        ;;
      --skip-homebrew)
        SKIP_HOMEBREW=true
        shift
        ;;
      --skip-packages)
        SKIP_PACKAGES=true
        shift
        ;;
      --skip-mas)
        SKIP_MAS=true
        shift
        ;;
      --skip-macos)
        SKIP_MACOS=true
        shift
        ;;
      --skip-ohmyzsh)
        SKIP_OHMYZSH=true
        shift
        ;;
      --skip-zsh)
        SKIP_ZSH=true
        shift
        ;;
      --skip-vim)
        SKIP_VIM=true
        shift
        ;;
      --skip-git)
        SKIP_GIT=true
        shift
        ;;
      --skip-ssh)
        SKIP_SSH=true
        shift
        ;;
      --skip-gpg)
        SKIP_GPG=true
        shift
        ;;
      --skip-antigravity)
        SKIP_ANTIGRAVITY=true
        shift
        ;;
      --skip-ghostty)
        SKIP_GHOSTTY=true
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        log_error "알 수 없는 옵션입니다: $1"
        usage
        exit 1
        ;;
    esac
  done
}

run_step() {
  local skip="$1"
  local label="$2"
  local script="$3"
  shift 3

  if [[ "$skip" == false ]]; then
    "$DOTFILES_DIR/scripts/$script" "$@"
  else
    log_warn "${label} 단계를 건너뜁니다."
  fi
}

main() {
  parse_args "$@"
  ensure_macos

  log_info "dotfiles 설정을 시작합니다 ($DOTFILES_DIR)"

  if [[ "$NO_UPGRADE" == true ]]; then
    export HOMEBREW_BUNDLE_NO_UPGRADE=1
  fi

  # Request sudo upfront only when a step that may require root privileges will run
  if [[ "$SKIP_PACKAGES" == false ]] || { [[ "$SKIP_HOMEBREW" == false ]] && ! init_brew_env; }; then
    ensure_sudo_keepalive
  fi

  # Avoid writing a temporary ~/.zprofile that step 6 will immediately back up and replace
  if [[ "$SKIP_ZSH" == false ]]; then
    SKIP_ZPROFILE_UPDATE=true run_step "$SKIP_HOMEBREW" "Homebrew 설치" "homebrew.sh"
  else
    run_step "$SKIP_HOMEBREW" "Homebrew 설치" "homebrew.sh"
  fi

  run_step "$SKIP_PACKAGES" "Brew 패키지 설치" "packages.sh"
  run_step "$SKIP_MAS" "Mac App Store 앱 설치" "mas.sh"
  run_step "$SKIP_MACOS" "macOS 환경 설정" "macos.sh"
  run_step "$SKIP_OHMYZSH" "Oh My Zsh 설치" "ohmyzsh.sh"
  run_step "$SKIP_ZSH" "Zsh 설정 링크" "zsh.sh"
  run_step "$SKIP_VIM" "Vim / Neovim 설정 링크" "vim.sh"
  run_step "$SKIP_GIT" "Git 설정 링크" "git.sh"
  run_step "$SKIP_SSH" "SSH 설정 링크" "ssh.sh"
  run_step "$SKIP_GPG" "GPG 설정 링크" "gpg.sh"
  run_step "$SKIP_ANTIGRAVITY" "Antigravity 설정 링크" "antigravity.sh"
  run_step "$SKIP_GHOSTTY" "Ghostty 설정 링크" "ghostty.sh"

  log_step "모든 설정이 완료되었습니다!"
}

main "$@"
