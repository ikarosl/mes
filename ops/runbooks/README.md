# Runbooks

服务器端 Compose、固定持久化目录与发布入口见 [Docker Compose 测试服务器部署](compose-server-deployment.md)。

[单机 Coolify 部署与恢复方案](coolify-single-server.md)说明目标配置、发布失败的处理、配套备份及 WSL 本地演练。

[API 镜像交付说明](api-image-release.md)覆盖 CI 成功后的 Docker Hub 镜像构建、不可变 digest 交付和后续部署顺序边界。

数据库 migration 后的首次 system seed、管理员初始化和可选演示数据见[数据库首次初始化](database-initialization.md)。

[MySQL／MinIO 备份与恢复](mysql-backup-restore.md)维护人工／半月／发布的配套备份、保留规则、SMTP 提醒及失败停写恢复入口；手动异地副本、配套恢复演练和邮件送达仍需部署验收。

正式上线前所需手册及完成状态集中见[运维手册待办](../../docs/roadmap.md#正式上线前运维手册待补齐)。
