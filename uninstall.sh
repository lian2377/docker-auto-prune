#!/usr/bin/env bash
set -euo pipefail

PURGE=0
if [[ "${1:-}" == "--purge" ]]; then
  PURGE=1
fi

ENV_PATH="/etc/default/auto_prune_docker"
SCRIPT_DEST="/usr/local/bin/auto_prune_docker.sh"
SERVICE_PATH="/etc/systemd/system/auto_prune_docker.service"
TIMER_PATH="/etc/systemd/system/auto_prune_docker.timer"
LOGROTATE_CONF="/etc/logrotate.d/auto_prune_docker"
LOG_FILE_DEFAULT="/var/log/auto_prune_docker.log"

# shellcheck source=/dev/null
[[ -f "$ENV_PATH" ]] && source "$ENV_PATH"
LOG_FILE="${LOG_FILE:-$LOG_FILE_DEFAULT}"

require_root() {
  if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
    echo "請以 root 或使用 sudo 執行此腳本" >&2
    exit 1
  fi
}

disable_units() {
  systemctl disable --now auto_prune_docker.timer 2>/dev/null || true
  systemctl stop auto_prune_docker.service 2>/dev/null || true
}

remove_files() {
  rm -f "$SERVICE_PATH" "$TIMER_PATH" "$LOGROTATE_CONF" "$SCRIPT_DEST"
  systemctl daemon-reload || true
}

purge_data() {
  rm -f "$ENV_PATH" "$LOG_FILE"
}

main() {
  require_root
  disable_units
  remove_files
  if [[ "$PURGE" -eq 1 ]]; then
    purge_data
    echo "已解除安裝並移除設定/日誌。"
  else
    echo "已解除安裝（保留設定與日誌）。如需移除請執行：sudo $0 --purge"
  fi
}

main "$@"
