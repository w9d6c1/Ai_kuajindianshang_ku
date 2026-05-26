#!/bin/bash
# FastGPT 自动备份脚本
# 功能：备份 PostgreSQL、MongoDB、MinIO 存储和知识库文件
# 保留最近 7 天备份

set -e

BACKUP_DIR="/root/fastgpt/backups"
DATE=$(date +%Y%m%d_%H%M%S)
BACKUP_PATH="$BACKUP_DIR/$DATE"
LOG_FILE="$BACKUP_DIR/backup.log"
RETENTION_DAYS=7

mkdir -p "$BACKUP_PATH"

log() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log "===== 开始备份 $DATE ====="

# 1. PostgreSQL 备份
log "[PostgreSQL] 开始备份..."
docker exec fastgpt-postgres pg_dump -U fastgpt fastgpt > "$BACKUP_PATH/postgres.sql" 2>>"$LOG_FILE"
if [ $? -eq 0 ]; then
  gzip "$BACKUP_PATH/postgres.sql"
  log "[PostgreSQL] 备份完成: postgres.sql.gz"
else
  log "[PostgreSQL] 备份失败!"
fi

# 2. MongoDB 备份
log "[MongoDB] 开始备份..."
docker exec fastgpt-mongo mongodump --out /tmp/mongodump --db fastgpt 2>>"$LOG_FILE"
docker cp fastgpt-mongo:/tmp/mongodump "$BACKUP_PATH/mongodump" 2>>"$LOG_FILE"
docker exec fastgpt-mongo rm -rf /tmp/mongodump
tar -czf "$BACKUP_PATH/mongodb.tar.gz" -C "$BACKUP_PATH" mongodump 2>>"$LOG_FILE"
rm -rf "$BACKUP_PATH/mongodump"
log "[MongoDB] 备份完成: mongodb.tar.gz"

# 3. MinIO 存储备份
log "[MinIO] 开始备份..."
docker exec fastgpt-minio mc alias set local http://localhost:9000 "${MINIO_ACCESS_KEY:-fastgpt}" "${MINIO_SECRET_KEY:-fastgpt123}" 2>>"$LOG_FILE" || true
if docker exec fastgpt-minio mc mirror local/fastgpt /tmp/minio_backup 2>>"$LOG_FILE"; then
  docker cp fastgpt-minio:/tmp/minio_backup "$BACKUP_PATH/minio_backup" 2>>"$LOG_FILE"
  docker exec fastgpt-minio rm -rf /tmp/minio_backup
  tar -czf "$BACKUP_PATH/minio.tar.gz" -C "$BACKUP_PATH" minio_backup 2>>"$LOG_FILE"
  rm -rf "$BACKUP_PATH/minio_backup"
  log "[MinIO] 备份完成: minio.tar.gz"
else
  log "[MinIO] 备份失败（mc mirror出错，跳过）"
fi

# 4. 知识库文件备份
log "[知识库文件] 开始备份..."
if [ -d "/root/fastgpt/files" ]; then
  tar -czf "$BACKUP_PATH/files.tar.gz" -C /root/fastgpt files 2>>"$LOG_FILE"
  log "[知识库文件] 备份完成: files.tar.gz"
else
  log "[知识库文件] 目录不存在，跳过"
fi

# 5. 清理过期备份
log "[清理] 删除 $RETENTION_DAYS 天前的备份..."
find "$BACKUP_DIR" -maxdepth 1 -type d -name "20*" -mtime +$RETENTION_DAYS -exec rm -rf {} \; 2>>"$LOG_FILE"
log "[清理] 过期备份已删除"

log "===== 备份结束 $DATE ====="
echo ""
