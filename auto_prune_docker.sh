#!/usr/bin/env bash
set -euo pipefail

ENV_FILE="/etc/default/auto_prune_docker"
LOG_FILE_DEFAULT="/var/log/auto_prune_docker.log"
LOCK_FILE_DEFAULT="/var/lock/auto_prune_docker.lock"
PRUNE_FLAGS_DEFAULT="-a -f"

# shellcheck source=/dev/null
[[ -f "$ENV_FILE" ]] && source "$ENV_FILE"

LOG_FILE="${LOG_FILE:-$LOG_FILE_DEFAULT}"
LOCK_FILE="${LOCK_FILE:-$LOCK_FILE_DEFAULT}"
DOCKER_PRUNE_FLAGS="${DOCKER_PRUNE_FLAGS:-$PRUNE_FLAGS_DEFAULT}"
DRY_RUN="${DRY_RUN:-0}"

ensure_log_path() {
  local log_dir
  log_dir="$(dirname "$LOG_FILE")"
  mkdir -p "$log_dir"
  touch "$LOG_FILE"
  chmod 644 "$LOG_FILE"
}

log() {
  local ts msg
  ts="$(date -Iseconds)"
  msg="$*"
  echo "$ts $msg" | tee -a "$LOG_FILE"
}

run_prune() {
  local -a flags cmd
  IFS=' ' read -r -a flags <<<"$DOCKER_PRUNE_FLAGS"
  cmd=(docker system prune "${flags[@]}")
  if [[ "$DRY_RUN" == "1" ]]; then
    cmd+=("--dry-run")
    log "DRY_RUN=1，僅顯示將清除的項目。"
  fi
  log "開始執行: ${cmd[*]}"
  if "${cmd[@]}"; then
    log "Docker 清理完成。"
  else
    log "Docker 清理失敗。" >&2
    return 1
  fi
}

main() {
  ensure_log_path
  exec 9>"$LOCK_FILE"
  if ! flock -n 9; then
    log "已有執行中的 auto_prune_docker，跳過此次執行。"
    exit 0
  fi
  run_prune
}

main "$@"
