#!/bin/bash
echo "===== 日常检查 $(date) ====="

# 1. 检查Docker容器状态
echo "--- 容器状态 ---"
docker compose -f /root/fastgpt/docker-compose.yml ps

# 2. 检查磁盘使用
echo "--- 磁盘使用 ---"
df -h | grep -E "^/dev|Filesystem"

# 3. 检查内存使用
echo "--- 内存使用 ---"
free -h

# 4. 检查Nginx状态
echo "--- Nginx状态 ---"
systemctl is-active nginx

# 5. 检查SSL证书有效期
echo "--- SSL证书 ---"
certbot certificates 2>/dev/null | grep "Expiry Date" || echo "未配置SSL"

# 6. 检查最近错误日志
echo "--- 最近错误 ---"
docker compose -f /root/fastgpt/docker-compose.yml logs --tail 20 api 2>&1 | grep -i error || echo "无错误"

echo "===== 检查完成 ====="
