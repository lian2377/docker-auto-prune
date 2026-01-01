# docker-auto-prune

自動化安裝與排程執行 Docker 清理腳本，含 systemd service/timer 與 logrotate 設定。

## 需求
- Linux 且使用 systemd
- 具 `docker`、`systemctl` 指令
- 需以 root 或 sudo 執行安裝

## 檔案說明
- `auto_prune_docker.sh`：執行 `docker system prune -a -f` 的清理腳本。
- `systemd/auto_prune_docker.service`：oneshot service，執行清理並將輸出寫到 `/var/log/auto_prune_docker.log`。
- `systemd/auto_prune_docker.timer`：開機後延遲執行，之後固定間隔觸發 service（可設定）。
- `logrotate/auto_prune_docker`：logrotate 設定模板，預設 5M 觸發、保留 5 份、compress/delaycompress/copytruncate。
- `config/auto_prune_docker.env`：設定範本，`install.sh` 會複製到 `/etc/default/auto_prune_docker`。
- `install.sh`：安裝腳本，將上述檔案安裝到系統路徑並啟用 timer。
- `uninstall.sh`：解除安裝腳本，`--purge` 可一併移除設定與日誌。

## 安裝與使用
```bash
sudo ./install.sh
```
- 會將 `auto_prune_docker.sh` 安裝到 `/usr/local/bin/auto_prune_docker.sh` 並設為可執行。
- 會安裝 service/timer 到 `/etc/systemd/system/`、logrotate 到 `/etc/logrotate.d/`，建立日誌檔並啟用 timer。
- 首次安裝會建立 `/etc/default/auto_prune_docker`，之後再執行 `install.sh` 會保留現有設定。

## 驗證
- 查看 timer 狀態：`systemctl status auto_prune_docker.timer`
- 查看 service 執行紀錄：`systemctl status auto_prune_docker.service` 或查看 `/var/log/auto_prune_docker.log`
- 手動觸發一次：`sudo systemctl start auto_prune_docker.service`

## 設定
- 編輯 `/etc/default/auto_prune_docker`（初次安裝會由範本建立）。主要變數：
  - `LOG_FILE`：日誌路徑，預設 `/var/log/auto_prune_docker.log`
  - `LOCK_FILE`：flock 鎖檔路徑，預設 `/var/lock/auto_prune_docker.lock`
  - `DOCKER_PRUNE_FLAGS`：傳給 `docker system prune` 的參數，預設 `-a -f`
  - `DRY_RUN`：設為 `1` 則使用 `--dry-run` 只列出將刪除的項目
  - `TIMER_INTERVAL`：排程間隔（systemd 的時間格式），預設 `3d`
  - `TIMER_BOOT_DELAY`：開機後首次執行的延遲，預設 `10m`
- 調整 `TIMER_INTERVAL`、`TIMER_BOOT_DELAY` 後需再次執行 `sudo ./install.sh` 套用新的 timer。

## 解除安裝
```bash
sudo ./uninstall.sh        # 移除 service/timer/logrotate/腳本，保留設定與日誌
sudo ./uninstall.sh --purge  # 連同設定與日誌一起移除
```
