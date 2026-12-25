#!/usr/bin/env bash
# Standalone script to provision or remove an isolated SMB file-transfer share on macOS.
# Not executed by install.sh; run explicitly only on machines that need SMB file sharing.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=scripts/lib/common.sh
source "$SCRIPT_DIR/lib/common.sh"

SMB_USER="${SMB_USER:-}"
SMB_FULLNAME="${SMB_FULLNAME:-}"
SMB_GROUP_GID=""
BASE_SHARE_ROOT="/Users/Shared"
SHARE_FOLDER="${SMB_SHARE_FOLDER:-}"
SHARE_DIR="${SMB_SHARE_DIR:-}"
SHARE_NAME="${SMB_SHARE_NAME:-}"
ENCRYPT_SMB=1
REMOVE_MODE=false
RESET_PASSWORD=false

usage() {
  cat <<EOF
Usage: $(basename "$0") [OPTIONS]

macOS에 비로그인 파일 전송 전용 SMB 계정과 공유 폴더를 구성합니다.
(install.sh에는 포함되지 않는 독립 실행 스크립트입니다.)

옵션을 생략하고 실행하면 /Users/Shared 하위 폴더 이름과 공유 전용 계정명을 대화형으로 입력받습니다.

Defaults:
  계정 이름:   대화형 입력 (Enter 시 transporter, 셸: /usr/bin/false, 홈: /dev/null, 숨김)
  공유 경로:   /Users/Shared/<입력한 폴더 이름>
  공유 이름:   폴더 이름과 동일
  전송 암호화: SMBv3 암호화 강제 (-E 1)

Options:
  --folder <name>     /Users/Shared 안에 생성(또는 제거)할 폴더 이름
  --user <name>       전용 SMB 계정 이름 (미지정 시 대화형 입력, 기본: transporter)
  --path <dir>        /Users/Shared 외 다른 절대 경로를 직접 지정할 때 사용
  --name <share>      SMB 공유 이름 (기본: 공유 경로의 폴더명)
  --no-encrypt        SMBv3 암호화 강제를 해제합니다 (구형 클라이언트 호환용)
  --reset-password    기존 전용 계정의 SMB 비밀번호를 재설정합니다
  --remove            공유 포인트와 전용 계정을 제거합니다 (공유 폴더 파일은 보존)
  -h, --help          이 도움말을 출력합니다
EOF
}

parse_args() {
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --folder)
        [[ $# -ge 2 ]] || { log_error "--folder 옵션에 값이 필요합니다."; exit 1; }
        SHARE_FOLDER="$2"
        shift 2
        ;;
      --user)
        [[ $# -ge 2 ]] || { log_error "--user 옵션에 값이 필요합니다."; exit 1; }
        SMB_USER="$2"
        shift 2
        ;;
      --path)
        [[ $# -ge 2 ]] || { log_error "--path 옵션에 값이 필요합니다."; exit 1; }
        SHARE_DIR="$2"
        shift 2
        ;;
      --name)
        [[ $# -ge 2 ]] || { log_error "--name 옵션에 값이 필요합니다."; exit 1; }
        SHARE_NAME="$2"
        shift 2
        ;;
      --no-encrypt)
        ENCRYPT_SMB=0
        shift
        ;;
      --reset-password)
        RESET_PASSWORD=true
        shift
        ;;
      --remove)
        REMOVE_MODE=true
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

resolve_local_user() {
  local user="${SUDO_USER:-$(id -un)}"
  if [[ "$user" == "root" || -z "$user" ]]; then
    log_error "root 계정이 아닌 일반 macOS 사용자 세션에서 실행하세요."
    exit 1
  fi
  printf '%s' "$user"
}

prompt_missing_inputs() {
  if [[ -n "$SHARE_DIR" && -n "$SHARE_FOLDER" ]]; then
    log_error "--path와 --folder 옵션은 동시에 사용할 수 없습니다."
    exit 1
  fi

  if [[ -z "$SHARE_DIR" && -z "$SHARE_FOLDER" ]]; then
    if [[ ! -t 0 ]]; then
      log_error "비대화형 환경에서는 --folder(또는 --path) 옵션을 지정해야 합니다."
      exit 1
    fi

    local folder_prompt="/Users/Shared 안에 생성할 폴더 이름: "
    if [[ "$REMOVE_MODE" == true ]]; then
      folder_prompt="/Users/Shared 안의 제거할 공유 폴더 이름: "
    fi

    while [[ -z "$SHARE_FOLDER" ]]; do
      read -r -p "$folder_prompt" SHARE_FOLDER
      SHARE_FOLDER="${SHARE_FOLDER#"${SHARE_FOLDER%%[![:space:]]*}"}"
      SHARE_FOLDER="${SHARE_FOLDER%"${SHARE_FOLDER##*[![:space:]]}"}"

      if [[ -z "$SHARE_FOLDER" ]]; then
        log_warn "폴더 이름을 입력해야 합니다."
      elif [[ "$SHARE_FOLDER" == "." || "$SHARE_FOLDER" == ".." || "$SHARE_FOLDER" == *"/"* ]]; then
        log_warn "경로 구분자('/')나 '.', '..' 없이 단일 폴더 이름만 입력하세요."
        SHARE_FOLDER=""
      fi
    done
  fi

  if [[ -z "$SHARE_DIR" ]]; then
    if [[ "$SHARE_FOLDER" == "." || "$SHARE_FOLDER" == ".." || "$SHARE_FOLDER" == *"/"* ]]; then
      log_error "유효하지 않은 폴더 이름입니다: $SHARE_FOLDER"
      exit 1
    fi
    SHARE_DIR="${BASE_SHARE_ROOT}/${SHARE_FOLDER}"
  fi

  if [[ -z "$SMB_USER" ]]; then
    if [[ ! -t 0 ]]; then
      log_error "비대화형 환경에서는 --user 옵션을 지정해야 합니다."
      exit 1
    fi

    local user_prompt="공유 전용 계정명 [transporter]: "
    if [[ "$REMOVE_MODE" == true ]]; then
      user_prompt="제거할 공유 전용 계정명 [transporter]: "
    fi

    local input_user=""
    read -r -p "$user_prompt" input_user
    input_user="${input_user#"${input_user%%[![:space:]]*}"}"
    input_user="${input_user%"${input_user##*[![:space:]]}"}"
    SMB_USER="${input_user:-transporter}"
  fi

  if [[ -z "$SMB_FULLNAME" ]]; then
    SMB_FULLNAME="$SMB_USER"
  fi
}

validate_config() {
  local local_user="$1"

  # Strip trailing slashes while preserving "/"
  while [[ "$SHARE_DIR" != "/" && "$SHARE_DIR" == */ ]]; do
    SHARE_DIR="${SHARE_DIR%/}"
  done

  if [[ -z "$SHARE_NAME" ]]; then
    SHARE_NAME="$(basename "$SHARE_DIR")"
  fi

  if [[ ! "$SMB_USER" =~ ^[a-z_][a-z0-9_-]{0,30}$ ]]; then
    log_error "유효하지 않은 계정 이름입니다: $SMB_USER"
    exit 1
  fi

  if [[ "$SMB_USER" == "root" || "$SMB_USER" == "$local_user" ]]; then
    log_error "전용 SMB 계정으로 '$SMB_USER'는 사용할 수 없습니다."
    exit 1
  fi

  if [[ "$SHARE_DIR" != /* ]]; then
    log_error "공유 경로는 절대 경로여야 합니다: $SHARE_DIR"
    exit 1
  fi

  case "$SHARE_DIR" in
    "/"|"/Users"|"/Users/Shared"|"$HOME"|"$HOME/Public")
      log_error "시스템 또는 상위 디렉토리를 직접 공유 경로로 지정할 수 없습니다: $SHARE_DIR"
      exit 1
      ;;
  esac

  if [[ -z "$SHARE_NAME" || "$SHARE_NAME" == *"/"* ]]; then
    log_error "유효하지 않은 공유 이름입니다: $SHARE_NAME"
    exit 1
  fi
}

user_exists() {
  dscl . -read "/Users/$1" >/dev/null 2>&1
}

group_exists() {
  dscl . -read "/Groups/$1" >/dev/null 2>&1
}

sharepoint_exists() {
  dscl . -read "/SharePoints/$1" >/dev/null 2>&1
}

ensure_isolated_group() {
  local group="$1"

  if ! group_exists "$group"; then
    log_info "격리용 전용 그룹 생성 중: $group"
    sudo dseditgroup -o create -r "$SMB_FULLNAME SMB Group" "$group"
  else
    log_info "전용 그룹이 이미 존재합니다: $group"
  fi

  SMB_GROUP_GID="$(dscl . -read "/Groups/$group" PrimaryGroupID | awk '{print $2}')"
  if [[ -z "$SMB_GROUP_GID" ]]; then
    log_error "그룹 '$group'의 GID를 확인할 수 없습니다."
    exit 1
  fi
}

ensure_smb_user() {
  local group_gid="$1"

  if ! user_exists "$SMB_USER"; then
    log_info "비로그인 SMB 전용 계정 생성 중: $SMB_USER"
    log_info "'$SMB_USER' 계정의 SMB 접속 비밀번호를 입력하세요 (입력 내용은 표시되지 않습니다)."
    sudo sysadminctl \
      -addUser "$SMB_USER" \
      -fullName "$SMB_FULLNAME" \
      -GID "$group_gid" \
      -shell /usr/bin/false \
      -home /dev/null \
      -password -

    if ! user_exists "$SMB_USER"; then
      log_error "'$SMB_USER' 계정 생성에 실패했습니다."
      exit 1
    fi
    log_success "전용 계정 생성 완료: $SMB_USER"
  else
    log_info "전용 계정이 이미 존재합니다: $SMB_USER"
    if [[ "$RESET_PASSWORD" == true ]]; then
      log_info "'$SMB_USER' 계정의 새 SMB 비밀번호를 입력하세요 (입력 내용은 표시되지 않습니다)."
      sudo sysadminctl -resetPasswordFor "$SMB_USER" -newPassword -
      log_success "비밀번호 재설정 완료: $SMB_USER"
    fi
  fi

  # Enforce non-login, no-home, hidden, and isolated-group attributes idempotently
  log_info "'$SMB_USER' 계정 보안 속성 적용 중 (로그인 차단, 홈 비활성화, 로그인 화면 숨김)..."
  sudo dscl . -create "/Users/$SMB_USER" UserShell /usr/bin/false
  sudo dscl . -create "/Users/$SMB_USER" NFSHomeDirectory /dev/null
  sudo dscl . -create "/Users/$SMB_USER" IsHidden 1
  sudo dscl . -create "/Users/$SMB_USER" PrimaryGroupID "$group_gid"

  # Ensure the sharing-only user is not in the SSH access group
  if group_exists "com.apple.access_ssh" && dseditgroup -o checkmember -m "$SMB_USER" com.apple.access_ssh >/dev/null 2>&1; then
    log_warn "'$SMB_USER' 계정이 SSH 허용 그룹에 포함되어 있어 제거합니다."
    sudo dseditgroup -o edit -d "$SMB_USER" -t user com.apple.access_ssh
  fi
}

configure_share_directory() {
  local local_user="$1"

  log_info "공유 디렉토리 생성 및 권한/ACL 설정 중: $SHARE_DIR"
  sudo mkdir -p "$SHARE_DIR"
  sudo chown "$local_user:wheel" "$SHARE_DIR"
  sudo chmod 700 "$SHARE_DIR"

  # Reset ACLs before re-applying so repeated runs never duplicate entries
  sudo chmod -N "$SHARE_DIR" 2>/dev/null || true

  local acl_perms="read,write,append,delete,readattr,writeattr,readextattr,writeextattr,readsecurity,list,search,add_file,add_subdirectory,delete_child,file_inherit,directory_inherit"
  sudo chmod +a "user:${local_user} allow ${acl_perms}" "$SHARE_DIR"
  sudo chmod +a "user:${SMB_USER} allow ${acl_perms}" "$SHARE_DIR"

  log_success "공유 디렉토리 권한 및 상속 ACL 적용 완료 ($local_user, $SMB_USER 전용)"
}

configure_sharepoint() {
  log_info "전역 SMB 게스트 접근 비활성화 중..."
  if ! sudo sysadminctl -smbGuestAccess off 2>/dev/null; then
    log_warn "전역 SMB 게스트 접근 설정 변경에 실패했습니다. 시스템 설정에서 게스트 접근이 꺼져 있는지 확인하세요."
  fi

  if sharepoint_exists "$SHARE_NAME"; then
    local existing_path
    existing_path="$(dscl . -read "/SharePoints/$SHARE_NAME" directory_path 2>/dev/null | awk 'NR==1 {sub(/^directory_path: */, ""); if (length($0) > 0) {print; exit}; next} {sub(/^ /, ""); print; exit}')"
    if [[ -n "$existing_path" && "$existing_path" != "$SHARE_DIR" ]]; then
      log_error "공유 이름 '$SHARE_NAME'이 이미 다른 경로($existing_path)로 등록되어 있습니다."
      log_error "다른 --name 값을 지정하거나 기존 공유를 먼저 제거하세요."
      exit 1
    fi

    log_info "기존 SMB 공유 포인트 업데이트 중: $SHARE_NAME -> $SHARE_DIR"
    sudo sharing -e "$SHARE_NAME" \
      -S "$SHARE_NAME" \
      -s 001 \
      -g 000 \
      -R 0 \
      -E "$ENCRYPT_SMB"
  else
    log_info "새 SMB 공유 포인트 등록 중: $SHARE_NAME -> $SHARE_DIR"
    sudo sharing -a "$SHARE_DIR" \
      -n "$SHARE_NAME" \
      -S "$SHARE_NAME" \
      -s 001 \
      -g 000 \
      -R 0 \
      -E "$ENCRYPT_SMB"
  fi

  log_success "SMB 공유 포인트 구성 완료 (게스트 차단, SMBv3 암호화=${ENCRYPT_SMB})"
}

enable_smb_service() {
  log_info "macOS SMB 파일 공유 서비스(com.apple.smbd) 활성화 중..."
  sudo launchctl enable system/com.apple.smbd 2>/dev/null || true

  if sudo launchctl bootstrap system /System/Library/LaunchDaemons/com.apple.smbd.plist 2>/dev/null; then
    log_success "SMB 서비스 시작 완료"
  elif sudo launchctl kickstart -k system/com.apple.smbd 2>/dev/null; then
    log_success "SMB 서비스 재시작 완료"
  else
    log_warn "CLI에서 SMB 서비스 자동 시작에 실패했습니다. 시스템 설정 > 일반 > 공유 > 파일 공유를 켜세요."
  fi
}

print_connection_guide() {
  local host_local
  host_local="$(scutil --get LocalHostName 2>/dev/null || hostname -s)"

  printf "\n"
  log_step "SMB 공유 구성 요약"
  printf "  공유 경로:   %s\n" "$SHARE_DIR"
  printf "  공유 이름:   %s\n" "$SHARE_NAME"
  printf "  전용 계정:   %s (비로그인 / 숨김 계정)\n" "$SMB_USER"
  printf "  SMBv3 암호화: %s\n" "$([[ "$ENCRYPT_SMB" -eq 1 ]] && echo "활성화 (-E 1)" || echo "비활성화 (-E 0)")"
  printf "  접속 주소:   smb://%s.local/%s\n" "$host_local" "$SHARE_NAME"
  printf "\n"

  log_warn "다른 플랫폼(Windows / Linux / Android) 접속 시 확인 사항:"
  printf "  1. NTLM 인증이 거부되면: 시스템 설정 > 일반 > 공유 > 파일 공유 > (i) > 옵션 >\n"
  printf "     'Windows 파일 공유'에서 '%s' 계정을 한 번 체크하고 비밀번호를 확인하세요.\n" "$SMB_USER"
  printf "  2. 구형 클라이언트가 SMBv3 암호화를 지원하지 않으면 '--no-encrypt' 옵션으로 재실행하세요.\n"
  printf "  3. 공용 Wi-Fi 사용 시 macOS 방화벽 및 파일 공유 활성화 상태에 유의하세요.\n"
}

remove_smb_setup() {
  local local_user="$1"

  log_step "SMB 공유 및 전용 계정 제거"

  if sharepoint_exists "$SHARE_NAME"; then
    log_info "SMB 공유 포인트 제거 중: $SHARE_NAME"
    sudo sharing -r "$SHARE_NAME"
    log_success "SMB 공유 포인트 제거 완료: $SHARE_NAME"
  else
    log_info "등록된 SMB 공유 포인트가 없습니다: $SHARE_NAME"
  fi

  if [[ -d "$SHARE_DIR" ]]; then
    log_info "공유 디렉토리 ACL 초기화 중 (데이터 파일은 유지됨): $SHARE_DIR"
    sudo chmod -N "$SHARE_DIR" 2>/dev/null || true
    sudo chown "$local_user:wheel" "$SHARE_DIR"
    sudo chmod 700 "$SHARE_DIR"
    log_warn "공유 폴더 데이터는 삭제하지 않았습니다: $SHARE_DIR"
  fi

  if user_exists "$SMB_USER"; then
    local current_shell
    current_shell="$(dscl . -read "/Users/$SMB_USER" UserShell 2>/dev/null | awk '{print $2}')"
    if [[ "$current_shell" != "/usr/bin/false" ]]; then
      log_error "'$SMB_USER' 계정의 셸이 /usr/bin/false가 아니므로 안전을 위해 삭제를 중단합니다 ($current_shell)."
      exit 1
    fi

    log_info "전용 계정 삭제 중: $SMB_USER"
    sudo sysadminctl -deleteUser "$SMB_USER"
    log_success "전용 계정 삭제 완료: $SMB_USER"
  else
    log_info "전용 계정이 존재하지 않습니다: $SMB_USER"
  fi

  if group_exists "$SMB_USER"; then
    log_info "전용 그룹 삭제 중: $SMB_USER"
    sudo dseditgroup -o delete "$SMB_USER"
    log_success "전용 그룹 삭제 완료: $SMB_USER"
  fi

  log_info "다른 공유 폴더에 영향을 주지 않도록 macOS 파일 공유 서비스(smbd) 자체는 유지했습니다."
}

main() {
  parse_args "$@"
  ensure_macos

  local local_user
  local_user="$(resolve_local_user)"
  prompt_missing_inputs
  validate_config "$local_user"
  ensure_sudo_keepalive

  if [[ "$REMOVE_MODE" == true ]]; then
    remove_smb_setup "$local_user"
    return 0
  fi

  log_step "SMB 파일 전송 전용 공유 구성"

  ensure_isolated_group "$SMB_USER"
  ensure_smb_user "$SMB_GROUP_GID"
  configure_share_directory "$local_user"
  configure_sharepoint
  enable_smb_service
  print_connection_guide
}

main "$@"
