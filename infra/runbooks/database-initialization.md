# 数据库首次初始化与演示数据

Coolify 负责容器配置与运行，数据库初始化使用 API 镜像内的命令。在空业务库依次运行 migration、状态检查、system seed 和管理员初始化。已有库正常升级只执行 migration 与状态检查，已有数据和账号按原样保留。

初始化前核对 API 的 `DB_HOST`、`DB_PORT`、`DB_NAME` 和账号权限，确认目标环境。存在 `running`／`failed` migration 时按[迁移安全](../../packages/database/docs/migration-safety.md)处理；清库、重建或重跑 demo 须有对应环境与范围的明确授权。

## 镜像内入口

在 Coolify 保存 API Compose 与运行变量，并确认 API 资源生成目录已存在。服务器上进入此资源的目录，使用其中生成的 Compose 与环境配置。目录中的资源 UUID 可从 Coolify API 资源地址取得。

```bash
cd '/data/coolify/services/替换为API资源UUID'
docker compose pull api
```

首次初始化或涉及 schema 升级前，先停止 API 及其他相关写入。使用与拟部署版本一致的 API 镜像执行一次性容器。

```bash
docker compose run -T --rm --no-deps --pull never api \
  node node_modules/@company/database/dist/migrate.js
docker compose run -T --rm --no-deps --pull never api \
  node node_modules/@company/database/dist/migrate-status.js
```

逐条确认命令成功。状态查询成功后，首次空库继续执行系统基础数据初始化。

```bash
docker compose run -T --rm --no-deps --pull never api \
  node node_modules/@company/database/dist/seed.js
```

System seed 不含账号凭证，可以幂等重跑。普通发布由 migration 发布版本化权限目录，无需重跑管理员初始化。

## 管理员初始化

在可信终端交互读取管理员密码，避免将明文密码写入命令历史。远程终端使用具备加密传输的连接。

```bash
read -rsp '请输入管理员密码: ' ADMIN_PASSWORD
echo
export ADMIN_PASSWORD
export ADMIN_USERNAME=admin
export ADMIN_DISPLAY_NAME='系统管理员'
docker compose run -T --rm --no-deps --pull never \
  -e ADMIN_USERNAME -e ADMIN_PASSWORD -e ADMIN_DISPLAY_NAME api \
  node node_modules/@company/database/dist/bootstrap-admin.js
unset ADMIN_PASSWORD ADMIN_USERNAME ADMIN_DISPLAY_NAME
```
内部运行：
```
export ADMIN_PASSWORD="xxx"
export ADMIN_USERNAME=hzbeat_admin
export ADMIN_DISPLAY_NAME='系统管理员'
node node_modules/@company/database/dist/bootstrap-admin.js
unset ADMIN_PASSWORD ADMIN_USERNAME ADMIN_DISPLAY_NAME
```



`bootstrap-admin` 重跑会按本次输入重置目标管理员密码。普通部署仅更新镜像与配置。

## 附件桶

使用 API 当前配置的端点、账号和桶名检查或创建私有业务桶。

```bash
docker compose run -T --rm --no-deps --pull never api \
  node dist/scripts/ensure-technical-file-bucket.js
```

完成后在 Coolify 启动 API，确认 `/api/health/ready` 返回数据库和对象存储 `up`，再通过 Web 登录。

## 可选演示数据

演示或联调环境可在 migration、system seed 与独立管理员初始化成功后显式执行。`ADMIN_USERNAME` 填已经初始化的管理员用户名，运行器将该账号 ID 用作样例的创建人和更新人。前提与重复执行范围见[演示数据说明](../../packages/database/demo/README.md)。

```bash
read -rsp '请输入演示账号密码（至少 6 位）: ' DEMO_USER_PASSWORD
echo
export DEMO_USER_PASSWORD
export ADMIN_USERNAME=admin # 改为独立初始化时使用的实际用户名。
docker compose run -T --rm --no-deps --pull never \
  -e NODE_ENV=development -e ALLOW_DEMO_SEED=1 -e DEMO_USER_PASSWORD -e ADMIN_USERNAME api \
  node node_modules/@company/database/dist/seed-demo.js
unset DEMO_USER_PASSWORD ADMIN_USERNAME
```
容器内直接初始化：
```
ADMIN_USERNAME=hzbeat_admin DEMO_USER_PASSWORD=123456 ALLOW_DEMO_SEED=1 NODE_ENV=development node node_modules/@company/database/dist/seed-demo.js
```
Demo seed 按业务编码幂等更新，管理员由 `bootstrap-admin` 单独创建与维护。
