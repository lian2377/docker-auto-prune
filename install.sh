#!/usr/bin/env bash
set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT_SRC="$BASE_DIR/auto_prune_docker.sh"
SERVICE_TEMPLATE="$BASE_DIR/systemd/auto_prune_docker.service"
TIMER_TEMPLATE="$BASE_DIR/systemd/auto_prune_docker.timer"
LOGROTATE_TEMPLATE="$BASE_DIR/logrotate/auto_prune_docker"
ENV_TEMPLATE="$BASE_DIR/config/auto_prune_docker.env"

SCRIPT_DEST="/usr/local/bin/auto_prune_docker.sh"
SERVICE_PATH="/etc/systemd/system/auto_prune_docker.service"
TIMER_PATH="/etc/systemd/system/auto_prune_docker.timer"
LOGROTATE_CONF="/etc/logrotate.d/auto_prune_docker"
ENV_PATH="/etc/default/auto_prune_docker"

LOG_FILE_DEFAULT="/var/log/auto_prune_docker.log"
TIMER_INTERVAL_DEFAULT="3d"
TIMER_BOOT_DELAY_DEFAULT="10m"

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "請以 root 或使用 sudo 執行此腳本" >&2
    exit 1
  fi
}

check_prereqs() {
  command -v systemctl >/dev/null 2>&1 || {
    echo "找不到 systemctl，請確認系統支援 systemd" >&2
    exit 1
  }
  [[ -f "$SCRIPT_SRC" && -f "$SERVICE_TEMPLATE" && -f "$TIMER_TEMPLATE" && -f "$LOGROTATE_TEMPLATE" && -f "$ENV_TEMPLATE" ]] || {
    echo "缺少必要檔案，請確認專案內的 script/service/timer/logrotate/config 範本存在" >&2
    exit 1
  }
}

install_env() {
  if [[ ! -f "$ENV_PATH" ]]; then
    install -Dm644 "$ENV_TEMPLATE" "$ENV_PATH"
    echo "已安裝預設設定檔到 $ENV_PATH"
  else
    echo "設定檔已存在，保留既有 $ENV_PATH"
  fi
}

load_env_vars() {
  # shellcheck source=/dev/null
  [[ -f "$ENV_PATH" ]] && source "$ENV_PATH"
  LOG_FILE="${LOG_FILE:-$LOG_FILE_DEFAULT}"
  TIMER_INTERVAL="${TIMER_INTERVAL:-$TIMER_INTERVAL_DEFAULT}"
  TIMER_BOOT_DELAY="${TIMER_BOOT_DELAY:-$TIMER_BOOT_DELAY_DEFAULT}"
}

install_script() {
  install -Dm755 "$SCRIPT_SRC" "$SCRIPT_DEST"
}

install_service() {
  install -Dm644 "$SERVICE_TEMPLATE" "$SERVICE_PATH"
}

install_timer() {
  sed \
    -e "s|@TIMER_INTERVAL@|$TIMER_INTERVAL|g" \
    -e "s|@TIMER_BOOT_DELAY@|$TIMER_BOOT_DELAY|g" \
    "$TIMER_TEMPLATE" | install -Dm644 /dev/stdin "$TIMER_PATH"
}

setup_logrotate() {
  sed "s|@LOG_FILE@|$LOG_FILE|g" "$LOGROTATE_TEMPLATE" | install -Dm644 /dev/stdin "$LOGROTATE_CONF"
}

prepare_log_file() {
  mkdir -p "$(dirname "$LOG_FILE")"
  touch "$LOG_FILE"
  chmod 644 "$LOG_FILE"
}

enable_timer() {
  systemctl daemon-reload
  systemctl enable --now auto_prune_docker.timer
}

main() {
  require_root
  check_prereqs
  install_env
  load_env_vars
  install_script
  install_service
  install_timer
  setup_logrotate
  prepare_log_file
  enable_timer
  echo "安裝完成：auto_prune_docker 排程已啟用，日誌位於 $LOG_FILE，間隔：$TIMER_INTERVAL"
}

main "$@"
