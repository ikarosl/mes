# 单机 Coolify 部署与恢复方案

云端隔离演练由 Coolify 管理 Web、API、MySQL 和 MinIO。仓库的 [SSH 与 Compose 部署手册](compose-server-deployment.md)适用于原发布流程。

## 发布和配置

隔离演练在 Coolify 的环境级共享变量中保存 `MES_SHARED_USER` 与 `MES_SHARED_PASSWORD`。API 的 `DB_USER`、`S3_ACCESS_KEY_ID` 和 MinIO 的 `MINIO_ROOT_USER` 引用 `{{environment.MES_SHARED_USER}}`，对应的三个密码引用 `{{environment.MES_SHARED_PASSWORD}}`。MySQL 业务账号与 root 使用相同密码时，持有任一服务凭据即持有 root 密码；已初始化实例须同步库内账号与 Coolify 数据库凭据，并验证新连接。JWT 签名密钥独立配置。

- GitHub Actions 负责测试、构建并将受影响的镜像推送到 Docker Hub。自动部署开关开启时，CI 通过后由 CD 将本次镜像的不可变 digest 交给 Coolify。手动发布选择同一 digest，同时发布 API 和 Web 时先等 API 就绪。关闭自动部署或 CI 失败时，线上继续运行当前版本。切换时让旧 SSH 作业和新面板只有一方能执行发布。[现有开关和镜像交付](api-image-release.md)
- 云端演练的 Web 和 API 各用一个 Coolify Compose 资源拉取预构建镜像。首次部署前创建 Docker 网络 `mes-switch-test-app`，两份 Compose 都以同名外部网络接入。Nginx 通过 Docker DNS 动态解析 `api:3000`，因此 API 初始化时可同时启动 Web 和访问静态登录页。业务登录须等 API 就绪。数据库与附件存储独立持久化，数据库、JWT、S3 变量在面板配置。
- 演练用 Web 直接发布 `80:80` 和 `443:443`，沿用 Certbot 证书和 HTTP 验证目录。使用内置旧模板的镜像时，通过 Web 的 Compose 配置提供[当前 Nginx 模板](../../infra/nginx/default.conf.template)。Certbot 的部署钩子须指向此 Web 容器并在重载前执行 `nginx -t`。
- 使用自有域名时，让 Coolify 代理负责公网 `80/443` 及 HTTPS 证书签发、续期。让 Web 在容器内提供 HTTP，并保留 `/api` 转发、上传限制和安全 Cookie 所需的外部 HTTPS。API、MySQL、MinIO S3 通过内部网络访问。现有 `公网 IP:8091` 由 Certbot 和 Web/Nginx 提供 HTTPS，Web 的内部 HTTP 端口会跳转。沿用旧地址时先保留原入口，独立验证后再切换。阿里云安全组和维护端口仍由管理员配置。[现有公网入口](compose-server-deployment.md#公网-ip-的-https-接入)

普通 Web 更新和已确认与现有数据库兼容的 API 更新可用滚动发布。应用通过内部端口接入代理，容器有就绪检查，机器留足新旧实例并存的资源。候选应用未就绪时保留旧实例。验收 API 使用 `/api/health/ready`。直接导入整个 Compose 项目不具备相同的应用级滚动行为。[Coolify 滚动发布条件](https://coolify.io/docs/applications/deployments/rolling-updates)

涉及数据库变更时，用一个发布任务暂停全部相关写入，创建配套恢复点，用候选 API 镜像执行 migration 和状态检查，再检查 API 就绪并开放 Web。停写后的失败保持维护状态。MySQL 可能仅提交部分 DDL，也可能迁移已完成而 API 启动失败。先核对迁移登记与实际表结构，再选择修正后启动新版，或恢复发布前的数据与镜像。恢复旧库前须核对恢复点之后是否已有新业务写入。[迁移中断处理](../../packages/database/docs/migration-safety.md#运行状态与中断)

## 数据备份与换机恢复

MySQL 先保留全库逻辑导出。日常备份可由 Coolify 调度。有迁移的发布必须等本次停写窗口的 SQL 导出和附件快照都成功，才登记恢复点。记录数据库备份及校验和、附件快照 ID、业务桶名、发布前 API/Web digest 和 MySQL 版本。同一恢复点的数据与快照须配套保留，避免一个任务清理掉另一个仍需使用的版本。现有格式和保留规则见[配套备份手册](mysql-backup-restore.md)。

附件正文可用 rclone 同步到专用缓存，按恢复点另存对象键、内容摘要、MIME、自定义元数据和标签，再交给 restic 对文件快照去重。Backrest 可作为 restic 的可选管理界面。停写前可预同步正文，在同一停写窗口核对清单，补齐新增内容、属性变化，并在本次快照中反映已删除的对象。分段上传或服务端加密时，S3 ETag 可能不能用作正文的 MD5，这些对象的变更识别须独立验证。直接把现有全量导出交给 restic 仍会完整读取源桶，应分别记录仓库新增字节和源端读取量。[restic 文件快照](https://restic.readthedocs.io/en/stable/040_backup.html)

恢复 SQL 到新库并选取恢复点记录的应用镜像。在具有附件回收功能的版本，零引用附件可由管理员移入回收站并物理清理。当前桶健康时，按恢复库应有内容的附件记录核对对象键、大小及内容摘要。现存对象完整可复用，已物理清理或损坏的对象按快照恢复并验证。桶丢失或需要替换损坏对象时，在隔离桶恢复后再切换。回退后桶内多出的对象可以保留。回退库里已无登记的对象不会出现在附件页面，后续清理前须核对仍保留的恢复点。

备份可先落本机。整盘损坏或换机需要有独立于原服务器、可读取的一套恢复材料。除数据库和附件外，保管已验证的镜像引用及拉取权限、Coolify 实例备份与对应 `APP_KEY`、应用和数据库凭据、备份仓库解密信息、许可证及所用 TLS 凭据。秘密单独加密保存。新机先准备私有网络、数据卷及必要的账号权限，恢复到隔离库和桶，使用匹配的镜像核验后再切流量。[Coolify 实例恢复](https://coolify.io/docs/core/backup-and-recovery/instance-restore)

## WSL 本地演练

本项目的本地演练使用用户已授权的 Docker Desktop 共享引擎。Coolify 对该引擎有管理权限，可以看见已有容器。操作限定在演练项目专用的容器、网络、卷、备份目录和本机端口内。开始前核对已用名称和端口。不修改、停止或清理日常开发资源，不执行引擎级 `prune`。所有业务数据和凭据均使用演练专用值。

1. 部署同一版本的 Web/API、MySQL 和对象存储，记下镜像标识。通过 HTTPS 登录，在测试业务记录绑定附件 A，保存文件摘要并建立恢复点。需要验证附件回收时，选择确实包含该功能的代码版本。
2. 新增附件 B 后再备份，记录第二次源端读取量与备份仓库增量。故意发布就绪检查失败的无迁移镜像，确认旧版仍可访问，再核对旧业务记录。
3. 将首个恢复点还原到新库和隔离桶，使用发布前镜像登录、下载 A 并比对摘要。在第二个恢复点核对 B。另在演练源中验证合法清理后仍可从对应快照恢复旧文件。记录停写时长及从空环境到能登录、下载所需时间。
4. 在演练库的独立副本上模拟结构变更后候选 API 无法启动，确认发布停在维护状态、旧 API 没有恢复写入。按上一步恢复并再次校验，保留失败库用于核对。
