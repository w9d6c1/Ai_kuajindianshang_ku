# FastGPT 跨境电商问答机器人运维手册

## 1. 项目概述
本项目基于 FastGPT v4.14+ 搭建跨境电商知识问答机器人「跨境通」，为跨境电商卖家提供亚马逊、Shopee、速卖通、TikTok Shop 等主流平台的运营咨询。使用 DeepSeek V4 Flash 作为底层大模型。

## 2. 服务架构

| 服务 | 容器名 | 端口 | 说明 |
|------|--------|------|------|
| FastGPT | fastgpt | 3000 | 主应用服务 |
| PostgreSQL + PgVector | fastgpt-postgres | 5432 | 向量数据库 |
| MongoDB | fastgpt-mongo | 27017 | 业务数据存储 |
| MinIO | fastgpt-minio | 9000/9090 | 对象存储（文件、图片） |

## 3. 日常操作

### 启动所有服务
```bash
cd /root/fastgpt
docker compose up -d
```

### 停止所有服务
```bash
cd /root/fastgpt
docker compose down
```

### 重启单个服务
```bash
docker compose restart fastgpt     # 重启FastGPT
docker compose restart postgres    # 重启PostgreSQL
docker compose restart mongo       # 重启MongoDB
docker compose restart minio       # 重启MinIO
```

### 查看日志
```bash
# 所有服务日志
docker compose logs -f

# 单个服务日志（最后100行 + 实时跟踪）
docker compose logs -f --tail 100 fastgpt
docker compose logs -f --tail 100 postgres
docker compose logs -f --tail 100 mongo
docker compose logs -f --tail 100 minio
```

### 查看服务状态
```bash
docker compose ps
```

## 4. 备份与恢复

### 手动备份
```bash
bash /root/fastgpt/scripts/backup.sh
```
备份文件保存在 `/root/fastgpt/backups/`，按日期归档。

### 设置定时备份（crontab）
```bash
crontab -e
# 每天凌晨3点执行备份
0 3 * * * bash /root/fastgpt/scripts/backup.sh
```

### 恢复步骤
```bash
# 恢复 PostgreSQL
docker exec -i fastgpt-postgres psql -U fastgpt fastgpt < postgres.sql

# 恢复 MongoDB
docker exec -i fastgpt-mongo mongorestore --drop mongodump/

# 恢复 MinIO
docker exec -i fastgpt-minio mc cp minio_backup/ local/fastgpt/
```

## 5. 日常检查

### 运行检查脚本
```bash
bash /root/fastgpt/scripts/daily_check.sh
```

### 检查要点
- 所有容器是否正常运行
- 磁盘使用率是否超过 80%
- Nginx 是否正常运行
- SSL 证书是否在有效期内
- 应用日志是否有 Error

## 6. 常见问题排查

### FastGPT 无法启动
1. 检查依赖服务是否就绪：`docker compose ps`
2. 查看日志：`docker compose logs fastgpt`
3. 检查 config.json 配置是否合法
4. 确认环境变量是否正确加载

### PostgreSQL 连接失败
1. 检查容器状态：`docker compose ps postgres`
2. 查看日志：`docker compose logs postgres`
3. 尝试重启：`docker compose restart postgres`

### MinIO 文件上传失败
1. 检查 MinIO 是否运行：`docker compose ps minio`
2. 检查控制台是否能访问：http://服务器IP:9090
3. 检查 AccessKey/SecretKey 配置是否一致

### 模型调用报错
1. 确认 DEEPSEEK_API_KEY 环境变量已正确设置
2. 检查 API 接口地址是否为 `https://api.deepseek.com/v1`
3. 确认网络能否访问 DeepSeek API

## 7. 关键链接

| 用途 | 地址 | 默认凭据 |
|------|------|---------|
| FastGPT 管理后台 | http://服务器IP:3000 | root / 123456 |
| MinIO 控制台 | http://服务器IP:9090 | fastgpt / fastgpt123 |
| DeepSeek API 平台 | https://platform.deepseek.com | - |
| DeepSeek API 文档 | https://api-docs.deepseek.com | - |

## 8. 环境变量说明

| 变量名 | 说明 | 默认值 |
|--------|------|--------|
| DEEPSEEK_API_KEY | DeepSeek API 密钥 | 必填 |
| DEFAULT_ROOT_PSW | FastGPT 管理员密码 | 123456 |
| MINIO_ACCESS_KEY | MinIO 访问密钥 | fastgpt |
| MINIO_SECRET_KEY | MinIO 密钥 | fastgpt123 |
| OPENAI_BASE_URL | API 基础地址 | https://api.deepseek.com/v1 |

## 9. 升级指南

1. 备份所有数据（执行 backup.sh）
2. 拉取最新镜像：`docker compose pull`
3. 重新创建容器：`docker compose up -d`
4. 验证功能正常
5. 更新 CHANGELOG.md
