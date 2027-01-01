#!/usr/bin/env bash
# 4. Configure macOS system preferences.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

ensure_macos

log_step "4. macOS 환경 설정 적용"

# Close System Settings first to prevent it from overriding changes
osascript -e 'tell application "System Settings" to quit' 2>/dev/null || true
osascript -e 'tell application "System Preferences" to quit' 2>/dev/null || true

# ------------------------------------------------------------------------------
# Appearance
# ------------------------------------------------------------------------------
log_info "화면 모드(다크 모드) 설정 적용 중..."

# Disable automatic Light/Dark switching and enable Dark Mode
defaults write NSGlobalDomain AppleInterfaceStyleSwitchesAutomatically -bool false
defaults write NSGlobalDomain AppleInterfaceStyle -string "Dark"

# Apply Dark Mode immediately in the active session when System Events is allowed
osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true' 2>/dev/null || true

# ------------------------------------------------------------------------------
# Keyboard & Input
# ------------------------------------------------------------------------------
log_info "키보드 및 입력 설정 적용 중..."

# Set a fast key repeat rate (lower values are faster)
defaults write NSGlobalDomain KeyRepeat -int 2
defaults write NSGlobalDomain InitialKeyRepeat -int 15

# Disable press-and-hold accent menu in favor of key repeat
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false

# Enable Keyboard Navigation to move focus between all UI controls with Tab
defaults write NSGlobalDomain AppleKeyboardUIMode -int 2

# Disable auto-correct, smart quotes, and smart dashes that interfere with coding
defaults write NSGlobalDomain NSAutomaticSpellingCorrectionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticCapitalizationEnabled -bool false
defaults write NSGlobalDomain NSAutomaticPeriodSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticQuoteSubstitutionEnabled -bool false
defaults write NSGlobalDomain NSAutomaticDashSubstitutionEnabled -bool false

# Work around macOS Tahoe (26.x) AutoFill heuristic bug (input lag / resource leaks)
MACOS_VERSION="$(sw_vers -productVersion)"
MACOS_MAJOR="${MACOS_VERSION%%.*}"
if [[ "$MACOS_MAJOR" == "26" ]]; then
  log_info "macOS Tahoe (${MACOS_VERSION}) 감지: AutoFill 휴리스틱 컨트롤러 전역 비활성화 적용 중..."
  defaults write NSGlobalDomain NSAutoFillHeuristicControllerEnabled -bool false
fi

# ------------------------------------------------------------------------------
# Trackpad
# ------------------------------------------------------------------------------
log_info "트랙패드 설정 적용 중..."

# Enable tap to click
defaults write com.apple.driver.AppleBluetoothMultitouch.trackpad Clicking -bool true
defaults write com.apple.AppleMultitouchTrackpad Clicking -bool true
defaults -currentHost write NSGlobalDomain com.apple.mouse.tapBehavior -int 1
defaults write NSGlobalDomain com.apple.mouse.tapBehavior -int 1

# ------------------------------------------------------------------------------
# Finder
# ------------------------------------------------------------------------------
log_info "Finder 설정 적용 중..."

# Show hidden files
defaults write com.apple.finder AppleShowAllFiles -bool true

# Show all filename extensions
defaults write NSGlobalDomain AppleShowAllExtensions -bool true

# Disable warning when changing a file extension
defaults write com.apple.finder FXEnableExtensionChangeWarning -bool false

# Show path bar and status bar
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder ShowStatusBar -bool true

# Keep folders on top when sorting by name
defaults write com.apple.finder _FXSortFoldersFirst -bool true

# Search the current folder by default
defaults write com.apple.finder FXDefaultSearchScope -string "SCcf"

# Use list view (Nlsv) in all Finder windows by default
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"

# Avoid creating .DS_Store files on network or USB volumes
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true

# ------------------------------------------------------------------------------
# Dock
# ------------------------------------------------------------------------------
log_info "Dock 설정 적용 중..."

# Enable Dock auto-hide and remove delay
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock autohide-delay -float 0
defaults write com.apple.dock autohide-time-modifier -float 0.3

# Set Dock icon size
defaults write com.apple.dock tilesize -int 48

# Hide recent applications in the Dock
defaults write com.apple.dock show-recents -bool false

# Use scale effect when minimizing windows
defaults write com.apple.dock mineffect -string "scale"

# Show only active (running) applications in the Dock
defaults write com.apple.dock static-only -bool true

# Make hidden application icons translucent in the Dock
defaults write com.apple.dock showhidden -bool true

# ------------------------------------------------------------------------------
# Menu Bar & Clock
# ------------------------------------------------------------------------------
log_info "메뉴 막대 및 시계 설정 적용 중..."

# Always automatically hide and show the menu bar (desktop and full screen)
defaults write NSGlobalDomain _HIHideMenuBar -bool true
defaults write NSGlobalDomain AppleMenuBarVisibleInFullscreen -bool false

# Use 24-hour time format system-wide and in the menu bar clock
defaults write NSGlobalDomain AppleICUForce24HourTime -bool true
defaults write com.apple.menuextra.clock Show24Hour -bool true

# ------------------------------------------------------------------------------
# Stage Manager
# ------------------------------------------------------------------------------
log_info "Stage Manager 설정 적용 중..."

# Enable Stage Manager globally
defaults write com.apple.WindowManager GloballyEnabled -bool true

# ------------------------------------------------------------------------------
# Screenshots
# ------------------------------------------------------------------------------
log_info "스크린샷 설정 적용 중..."

SCREENSHOT_DIR="$HOME/Downloads"
mkdir -p "$SCREENSHOT_DIR"
defaults write com.apple.screencapture location -string "$SCREENSHOT_DIR"
defaults write com.apple.screencapture type -string "png"
defaults write com.apple.screencapture disable-shadow -bool true

# ------------------------------------------------------------------------------
# TextEdit
# ------------------------------------------------------------------------------
log_info "TextEdit 설정 적용 중..."

osascript -e 'tell application "TextEdit" to quit' 2>/dev/null || true

# TextEdit is sandboxed; warn instead of aborting if terminal lacks Full Disk Access
if defaults write com.apple.TextEdit RichText -int 0 2>/dev/null; then
  defaults write com.apple.TextEdit NSShowAppCentricOpenPanelInsteadOfUntitledFile -bool false
  defaults write com.apple.TextEdit author -string "Shion"
  defaults write com.apple.TextEdit NSFixedPitchFont -string "NanumGothic"
  defaults write com.apple.TextEdit NSFixedPitchFontSize -int 16
  defaults write com.apple.TextEdit WidthInChars -int 64
  defaults write com.apple.TextEdit HeightInChars -int 32
else
  log_warn "TextEdit 설정 쓰기가 차단되었습니다. 터미널 앱에 전체 디스크 접근 권한을 부여한 뒤 다시 실행하세요."
fi

# ------------------------------------------------------------------------------
# Spotlight
# ------------------------------------------------------------------------------
log_info "Spotlight 설정 적용 중..."

# Disable "Help Apple Improve Search" (2 = opted out)
if ! defaults write com.apple.assistant.support "Search Queries Data Sharing Status" -int 2 2>/dev/null; then
  log_warn "Spotlight 검색 데이터 공유 설정 쓰기가 차단되었습니다. 시스템 설정 > Spotlight에서 수동으로 변경하세요."
fi

# ------------------------------------------------------------------------------
# Google Chrome
# ------------------------------------------------------------------------------
log_info "Google Chrome 설정 적용 중..."

# Disable the default browser check and prompt
defaults write com.google.Chrome DefaultBrowserSettingEnabled -bool false

# ------------------------------------------------------------------------------
# Apply Changes
# ------------------------------------------------------------------------------
log_info "변경 사항 반영을 위해 관련 macOS 프로세스를 재시작합니다..."

for app in "Dock" "Finder" "SystemUIServer" "ControlCenter" "Spotlight"; do
  killall "$app" >/dev/null 2>&1 || true
done

log_success "macOS 환경 설정 완료 (일부 설정은 로그아웃 또는 재부팅 후 완전히 적용됩니다.)"
