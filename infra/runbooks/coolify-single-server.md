# 单机 Coolify 部署

Coolify 管理同一台服务器上的 Web、API、MySQL 和 MinIO。Web 容器的 Nginx 提供公网 HTTP 跳转与 HTTPS，宿主机 Certbot 管理证书续期。镜像构建和交付见[镜像手册](api-image-release.md)，变量归属与 Coolify 共享引用统一见 [deploy.env.example](../deploy.env.example)。

## 资源与持久化

| Coolify 资源 | 仓库配置 | 职责 |
| --- | --- | --- |
| MySQL 原生数据库 | 面板中的数据库设置 | MySQL 8.4、数据库账号、初始库和持久化卷 |
| MySQL Compose（新实例可选） | [mysql.yml](../compose/coolify/mysql.yml) | MySQL 8.4、独立命名卷，通过 API 所在的数据库网络提供 `3306` |
| MinIO Compose | [minio.yml](../compose/coolify/minio.yml) | 对象存储、命名数据卷及许可证文件 |
| API Compose | [api.yml](../compose/coolify/api.yml) | 拉取预构建 API 镜像并注入运行变量 |
| Web Compose | [web.yml](../compose/coolify/web.yml) | 拉取预构建 Web 镜像，挂载证书，默认发布 `80:80` 和 `443:443` |

使用模板建立第二个数据库时，在同一环境新建「Docker Compose Empty」资源，粘贴 `mysql.yml`，按 env 示例的 MySQL Compose 分组填写变量。每个新资源使用自己的数据卷，模板只提供内网连接，可与发布 `13306` 的原库并行运行。切库时从新资源的「预览生成的 Compose」核对 `mysql` 服务的 `container_name`，将这个唯一名称用作 API 的 `DB_HOST`。

MinIO 的命名卷由 Docker 管理实际目录，重建容器继续使用同一卷。首次创建资源后，在“持久化存储”确认或建立与 Compose 相同源路径和目标路径的许可证文件挂载，填写 Content 并保存，再启动服务。Coolify 将许可证保存到资源目录并挂入容器。更换卷名会使用另一份数据，删除卷会删除该卷中的对象。

Web 只读挂载整个 `/etc/letsencrypt`，保留 `live/` 到 `archive/` 的软链接；HTTP 验证目录为 `/srv/easy-mes/acme-challenge`，挂到 `/var/www/acme`。新建环境须先准备匹配入口地址的证书和验证目录，再启动 Web。

## 网络与端口

首次部署前，在服务器创建 API/Web 共用的 Docker 网络。

```bash
docker network create mes-switch-test-app
```

API 和 Web 的 Compose 都将该网络声明为 external。如果同一服务器部署多个 MES 环境，为每个环境创建独立网络，并在该环境的两份 Compose 中使用相同网络名。API 还接入数据库和 MinIO 资源网络，网络变量取值见 [deploy.env.example](../deploy.env.example)。

Web 通过 `api:${API_PORT}` 访问 API，Nginx 使用 Docker DNS 跟随容器地址变化。API 就绪前，静态登录页可访问，业务请求和依赖 API 的 Web 健康检查仍会失败。

API 与 MinIO S3 API 由容器网络访问。维护入口的公网可达范围由安全组和宿主机防火墙配置。

## 部署与换库

1. 选择已推送的 API/Web 版本，分别填写对应资源的 `API_IMAGE`、`WEB_IMAGE`。镜像标签及 digest 的选择见[镜像手册](api-image-release.md)。
2. 启动 MySQL 和 MinIO，确认健康检查通过并按初始化需求准备私有业务桶。首次业务库按[初始化手册](database-initialization.md)执行 migration、system seed 和管理员初始化。
3. 部署 API 和 Web，验证 `https://<入口地址>/api/health/ready` 返回 200，数据库与对象存储状态均为 `up`，再登录管理端检查业务入口。
4. 更换数据库时，先准备兼容数据库和账号授权，按[迁移安全](../../packages/database/docs/migration-safety.md)处理停写与数据核验。在 API 资源修改 `DB_HOST` 并重新部署；目标端口、库名或凭据不同则一并更新对应变量。重新验证 readiness、登录及业务数据。

如果当前 Web 资源用 Coolify Compose 的 `configs` 覆盖 Nginx 模板，切换到已内置当前模板的镜像时可一并移除覆盖。配置或环境变量修改后，重新部署对应资源使变更生效。[Nginx 模板](../nginx/default.conf.template)

已有库升级只运行 migration 和状态查询。涉及 schema 变化的发布先暂停全部相关写入，确认配套恢复点可用，再运行候选镜像的 migration。迁移或启动失败时保持停写，核对迁移登记与实际结构后再决定恢复方式。执行顺序与中断规则统一由[迁移安全](../../packages/database/docs/migration-safety.md)维护。

## 证书续期

将 [reload-web-tls.sh](../scripts/reload-web-tls.sh) 安装为 Certbot deploy hook。脚本中的 Web 容器名对应云端 Coolify Web 资源，资源重建为新 UUID 后须同步此名称。

```bash
install -o root -g root -m 750 infra/scripts/reload-web-tls.sh \
  /etc/letsencrypt/renewal-hooks/deploy/easy-mes-reload
```

Certbot 的 `easy-mes` 证书使用 webroot `/srv/easy-mes/acme-challenge`。确认公网 HTTP 验证路径能读取该目录中的验证文件，普通 HTTP 请求跳转 HTTPS。续期钩子仅处理 `/etc/letsencrypt/live/easy-mes`，先校验 Nginx 配置再 reload，使运行中的 Web 使用更新后的证书。

手动核对钩子时使用已签发证书的 lineage。

```bash
RENEWED_LINEAGE=/etc/letsencrypt/live/easy-mes \
  /etc/letsencrypt/renewal-hooks/deploy/easy-mes-reload
```

## 备份与恢复边界

MySQL 数据与附件对象共同组成业务恢复点，镜像、数据库连接、MinIO 凭据、许可证和 TLS 配置须能配套恢复。备份工具与定时调度在部署环境配置，仓库保留数据库迁移的停写、核验与失败恢复约定。恢复材料须在独立目标验证后用于切换，备份完成和 API 健康检查通过都不能代替业务数据与附件核对。[迁移安全](../../packages/database/docs/migration-safety.md)
