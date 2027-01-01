# dotfiles

macOS 개발 환경을 한 번에 초기화하기 위한 dotfiles 프로젝트입니다.

## 프로젝트 구조

```text
.
├── install.sh              # 엔트리 스크립트 (전체 단계 순차 실행)
├── Brewfile                # Homebrew로 일괄 설치할 패키지 목록
├── Brewfile.mas            # mas CLI로 설치할 Mac App Store 앱 목록
├── config/
│   ├── antigravity/
│   │   ├── cli-settings.json # Antigravity CLI 설정 프리셋 (~/.gemini/antigravity-cli/settings.json)
│   │   └── ide-settings.json # Antigravity IDE 설정 프리셋 (~/Library/Application Support/Antigravity IDE/User/settings.json)
│   ├── ghostty/
│   │   └── config          # Ghostty 터미널 설정 프리셋 (~/.config/ghostty/config)
│   ├── git/
│   │   ├── gitconfig       # Git 글로벌 설정 프리셋 (~/.gitconfig)
│   │   └── ignore          # Git 글로벌 무시 목록 (~/.gitignore_global)
│   ├── gnupg/
│   │   ├── gpg.conf        # GnuPG 설정 프리셋 (~/.gnupg/gpg.conf)
│   │   └── gpg-agent.conf  # gpg-agent / pinentry-mac 설정 (~/.gnupg/gpg-agent.conf)
│   ├── nvim/
│   │   └── init.vim        # Neovim 진입점 (~/.config/nvim/init.vim, ~/.vimrc 공유)
│   ├── ssh/
│   │   └── config          # SSH 클라이언트 설정 프리셋 (~/.ssh/config)
│   ├── vim/
│   │   └── vimrc           # Vim / Neovim 공용 설정 프리셋 (~/.vimrc)
│   └── zsh/
│       ├── zprofile        # Zsh 로그인 셸 설정 프리셋 (~/.zprofile)
│       ├── zshrc           # Zsh 대화형 셸 설정 프리셋 (~/.zshrc)
│       └── zsh_aliases     # Zsh 별칭 프리셋 (~/.zsh_aliases)
├── scripts/
│   ├── lib/
│   │   └── common.sh       # 공통 로깅, sudo 유지, 심볼릭 링크 헬퍼
│   ├── homebrew.sh         # 1. Homebrew 설치 및 ~/.zprofile PATH 설정
│   ├── packages.sh         # 2. Brewfile 기반 패키지 일괄 설치
│   ├── mas.sh              # 3. mas CLI 기반 Mac App Store 앱 설치
│   ├── macos.sh            # 4. macOS 시스템 환경 설정 (defaults)
│   ├── ohmyzsh.sh          # 5. Oh My Zsh 무인 설치 (~/.oh-my-zsh)
│   ├── zsh.sh              # 6. ~/.zprofile, ~/.zshrc, ~/.zsh_aliases 심볼릭 링크
│   ├── vim.sh              # 7. ~/.vimrc, ~/.config/nvim/init.vim 심볼릭 링크
│   ├── git.sh              # 8. ~/.gitconfig, ~/.gitignore_global 심볼릭 링크
│   ├── ssh.sh              # 9. ~/.ssh/config 심볼릭 링크 및 권한(700/600) 설정
│   ├── gpg.sh              # 10. ~/.gnupg/gpg.conf, gpg-agent.conf 심볼릭 링크 및 권한 설정
│   ├── antigravity.sh      # 11. Antigravity CLI / IDE settings.json 심볼릭 링크
│   ├── ghostty.sh          # 12. ~/.config/ghostty/config 심볼릭 링크
│   └── smb.sh              # [독립 실행] 비로그인 전용 계정 및 /Users/Shared SMB 공유 폴더 구성
└── README.md
```

## 사용 방법

### 전체 실행

```bash
./install.sh
```

실행 순서:
1. **Homebrew 설치** (`scripts/homebrew.sh`): 미설치 시 Homebrew를 설치하고 Apple Silicon(`/opt/homebrew`) 및 Intel(`/usr/local`) 경로를 자동 감지해 `~/.zprofile`에 등록합니다.
2. **Homebrew 패키지 일괄 설치** (`scripts/packages.sh`): `brew update` 후 `Brewfile`에 정의된 패키지를 `brew bundle`로 한 번에 설치합니다 (`mas` CLI 포함). `.pkg` 인스톨러가 포함된 Cask 설치 중 비밀번호 입력으로 멈추지 않도록 시작 시 `sudo` 인증을 한 번 받고 백그라운드에서 세션을 자동 갱신합니다.
3. **Mac App Store 앱 설치** (`scripts/mas.sh`): `Brewfile.mas`에 정의된 앱을 `mas` CLI + `brew bundle`로 설치합니다. (사전에 Mac App Store 앱에 로그인되어 있어야 합니다.)
4. **macOS 환경 설정** (`scripts/macos.sh`): 화면 모드(다크 모드), 키보드(macOS Tahoe 26.x 감지 시 AutoFill 휴리스틱 버그 우회를 위한 `NSAutoFillHeuristicControllerEnabled` 전역 비활성화 포함), 트랙패드, Finder, Dock, 메뉴 막대/시계, Stage Manager, 스크린샷(`~/Downloads`), TextEdit, Spotlight, Google Chrome 설정을 적용하고 관련 프로세스를 재시작합니다.
5. **Oh My Zsh 설치** (`scripts/ohmyzsh.sh`): 미설치 시 `~/.oh-my-zsh`에 무인 모드로 설치합니다 (`RUNZSH=no`, `CHSH=no`, `KEEP_ZSHRC=yes`로 기존 `~/.zshrc`를 보존하며, 이미 설치되어 있으면 스킵).
6. **Zsh 설정 프리셋 링크** (`scripts/zsh.sh`): `config/zsh/zprofile`, `config/zsh/zshrc`, `config/zsh/zsh_aliases`를 각각 `~/.zprofile`, `~/.zshrc`, `~/.zsh_aliases`로 심볼릭 링크합니다 (Oh My Zsh, `brew shellenv`, `pnpm`, `flutter`, `Android SDK`, `mise`, `fzf`, `gnupg` 연동 및 별칭 포함). 기존 파일이 있으면 타임스탬프 백업 후 연결합니다.
7. **Vim / Neovim 설정 프리셋 링크** (`scripts/vim.sh`): `config/vim/vimrc`를 `~/.vimrc`로, `config/nvim/init.vim`을 `~/.config/nvim/init.vim`으로 심볼릭 링크해 Vim과 Neovim(`vim` 별칭) 모두 동일한 설정을 공유하도록 합니다.
8. **Git 글로벌 설정 프리셋 링크** (`scripts/git.sh`): `config/git/gitconfig`와 `config/git/ignore`를 각각 `~/.gitconfig`, `~/.gitignore_global`로 심볼릭 링크합니다 (커밋·태그 GPG 서명 활성화 포함).
9. **SSH 설정 프리셋 링크** (`scripts/ssh.sh`): `config/ssh/config`를 `~/.ssh/config`로 심볼릭 링크하고 `~/.ssh`(700) 및 `config`(600) 권한을 적용합니다. (개인키 파일은 Git에 포함하지 않으며 `~/.ssh/`에 직접 배치합니다.)
10. **GPG 설정 프리셋 링크** (`scripts/gpg.sh`): `config/gnupg/gpg.conf`, `config/gnupg/gpg-agent.conf`를 `~/.gnupg/`로 심볼릭 링크하고 권한(`700`/`600`)을 적용한 뒤 `gpg-agent`를 재시작합니다. (개인키 파일은 Git에 포함하지 않으며 `~/.gnupg/`에서 직접 관리합니다.)
11. **Antigravity 설정 프리셋 링크** (`scripts/antigravity.sh`): `config/antigravity/cli-settings.json`을 `~/.gemini/antigravity-cli/settings.json`으로, `config/antigravity/ide-settings.json`을 `~/Library/Application Support/Antigravity IDE/User/settings.json`으로 각각 심볼릭 링크합니다. 기존 파일이 있으면 타임스탬프 백업 후 연결합니다.
12. **Ghostty 설정 프리셋 링크** (`scripts/ghostty.sh`): `config/ghostty/config`를 `~/.config/ghostty/config`로 심볼릭 링크합니다 (폰트, 테마, macOS 탭/Option-as-Alt, Zsh 셸 통합 포함). 기존 파일이 있으면 타임스탬프 백업 후 연결합니다.

### 옵션으로 실행 제어

```bash
./install.sh --no-upgrade
./install.sh --skip-mas
./install.sh --skip-macos
./install.sh --skip-homebrew --skip-packages --skip-mas --skip-ohmyzsh --skip-zsh --skip-vim --skip-git --skip-ssh --skip-gpg --skip-antigravity --skip-ghostty
./install.sh --help
```

### 개별 스크립트 실행

```bash
./scripts/homebrew.sh
./scripts/packages.sh
./scripts/mas.sh
./scripts/macos.sh
./scripts/ohmyzsh.sh
./scripts/zsh.sh
./scripts/vim.sh
./scripts/git.sh
./scripts/ssh.sh
./scripts/gpg.sh
./scripts/antigravity.sh
./scripts/ghostty.sh
```

### 독립 실행 스크립트 (`install.sh` 미포함)

```bash
# 대화형 입력으로 /Users/Shared 하위 폴더 이름과 전용 계정명을 지정해 SMB 공유 구성
./scripts/smb.sh

# 옵션으로 직접 지정하거나 구형 클라이언트 호환 / 비밀번호 재설정 / 제거
./scripts/smb.sh --folder Share --user magician
./scripts/smb.sh --no-encrypt
./scripts/smb.sh --reset-password
./scripts/smb.sh --remove
```

## 커스터마이징

- **패키지 목록 수정**: `Brewfile`에 원하는 `brew`, `cask` 항목을 추가하거나 주석을 해제하세요.
  - 현재 Mac에 설치된 Homebrew 목록을 그대로 내보내려면 아래 명령을 실행하세요:
    ```bash
    brew bundle dump --describe --force
    ```
- **Mac App Store 앱 목록 수정**: `Brewfile.mas`에 `mas "<앱 이름>", id: <앱 ID>` 형식으로 추가하거나 주석을 해제하세요.
  - 현재 설치된 App Store 앱 ID 확인: `mas list`
  - App Store에서 앱 ID 검색: `mas search "<앱 이름>"`
  - 최신 macOS에서는 `mas signin`이 지원되지 않으므로, 실행 전에 Mac App Store 앱에서 Apple 계정으로 먼저 로그인해야 합니다.
- **macOS 환경 설정 수정**: `scripts/macos.sh`에서 원하는 `defaults write` 항목을 추가·수정하거나 제거하세요.
  - **macOS Tahoe(26.x) AutoFill 휴리스틱 비활성화 원복**: OTP 자동완성 등 시스템 휴리스틱 자동완성을 다시 켜려면 아래 명령을 실행한 뒤 앱을 재시작(또는 재로그인)하세요:
    ```bash
    defaults delete NSGlobalDomain NSAutoFillHeuristicControllerEnabled
    ```
- **Zsh / Oh My Zsh 설정 수정**: `config/zsh/zprofile`(환경변수/`PATH`), `config/zsh/zshrc`(Oh My Zsh 테마·플러그인 및 대화형 셸 연동), `config/zsh/zsh_aliases`(별칭)를 편집하면 심볼릭 링크로 즉시 반영됩니다. 머신별 로컬 설정은 `~/.zprofile.local`, `~/.zshrc.local`에 두면 자동으로 로드되며 Git에 포함되지 않습니다.
- **Vim / Neovim 설정 수정**: `config/vim/vimrc`를 편집하면 `~/.vimrc`와 `~/.config/nvim/init.vim` 모두에 즉시 반영됩니다. 머신별 추가 설정은 `~/.vimrc.local`에 작성하면 자동 로드됩니다.
- **Git 글로벌 설정 수정**: `config/git/gitconfig`(`user.name`, `user.email`, GPG 커밋/태그 서명 포함)와 `config/git/ignore`를 편집하면 심볼릭 링크로 즉시 반영됩니다. GPG 키 UID가 `user.email`과 다르다면 `user.signingkey` 주석을 해제해 키 ID를 지정하세요.
- **GPG 설정 수정**: `config/gnupg/gpg.conf`, `config/gnupg/gpg-agent.conf`를 편집하면 심볼릭 링크로 즉시 반영됩니다 (`pinentry-mac`으로 macOS 키체인 연동 지원).
- **SSH 설정 수정**: `config/ssh/config`를 편집하면 심볼릭 링크로 즉시 반영됩니다. 머신별 추가 호스트는 `~/.ssh/config.local`에 작성하면 자동 포함됩니다. 개인키(`~/.ssh/*-GitHub` 등)는 별도로 배치 후 `chmod 600`으로 권한을 설정하세요.
- **Antigravity 설정 수정**:
  - CLI 설정: `config/antigravity/cli-settings.json` (`$schema` 포함으로 에디터 자동완성 지원)
  - IDE 에디터 설정: `config/antigravity/ide-settings.json`
  - 두 파일 모두 심볼릭 링크로 연결되어 수정 시 즉시 반영됩니다.
- **Ghostty 설정 수정**: `config/ghostty/config`를 편집하면 `~/.config/ghostty/config` 심볼릭 링크에 즉시 반영됩니다 (`Cmd+Shift+,`로 재로드). 머신별 추가 설정은 `~/.config/ghostty/config.local`에 작성하면 자동 로드되며 Git에 포함되지 않습니다.
- **SMB 파일 공유 설정 (`scripts/smb.sh`)**: `install.sh`에는 포함되지 않으며 필요한 Mac에서만 직접 실행합니다.
  - **Windows / Linux / Android에서 NTLMv2 인증이 거부되는 경우**: macOS에서 CLI로 생성한 계정은 NTLM 해시가 바로 활성화되지 않을 수 있습니다. 최초 1회 **시스템 설정 > 일반 > 공유 > 파일 공유 > (i) > 옵션 > "Windows 파일 공유"**에서 전용 계정을 체크하고 비밀번호를 입력해 활성화하세요.
  - **구형 클라이언트 연결 실패 시**: SMBv3 전송 암호화(`-E 1`)를 지원하지 않는 클라이언트라면 `./scripts/smb.sh --no-encrypt`로 재실행해 암호화 강제를 해제할 수 있습니다.
  - **보안 참고**: 공용 Wi-Fi 환경에서는 TCP 445 포트가 로컬 네트워크에 노출되므로 macOS 방화벽 및 파일 공유 활성화 상태에 유의하세요.
