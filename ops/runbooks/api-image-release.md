# Monorepo 应用镜像交付

`main` 的 CI 全部通过后调用[镜像工作流](../../.github/workflows/cd-images.yml)，构建并推送受影响的 API／Web 镜像。共享包变更按依赖关系传播，Dockerfile、Nginx 和根构建配置也计入影响。判断实现见[发布影响分析](../../scripts/detect-release-changes.mjs)。Coolify 使用选定镜像执行部署。

## 本地构建

在仓库根目录运行 API 构建快捷命令。

```bash
pnpm image:build:api
```

它使用 [API Dockerfile](../../infra/docker/api.Dockerfile)构建本地镜像 `easy-mes-api:local`。Web 可直接使用对应 Dockerfile 构建。

```bash
docker build -f infra/docker/web.Dockerfile -t easy-mes-web:local .
```

构建后选择 Docker Hub 仓库和本次版本标签，再显式执行推送。

```bash
docker tag easy-mes-api:local <username>/easy-mes-api:<version>
docker tag easy-mes-web:local <username>/easy-mes-web:<version>
docker push <username>/easy-mes-api:<version>
docker push <username>/easy-mes-web:<version>
```

## CI 产物

工作流使用 `<DOCKER_HUB_USERNAME>/easy-mes-api` 和 `<DOCKER_HUB_USERNAME>/easy-mes-web`，所需 GitHub Actions secrets 为 `DOCKER_HUB_USERNAME` 与 `DOCKER_HUB_TOKEN`。

每个发布镜像包含 `git-<完整 Git SHA>` 和 `latest` 标签。工作流摘要记录镜像 digest，BuildKit provenance 与 SBOM 随镜像发布。部署时选定不可变版本或 `repository@sha256:...`，在 Coolify 对应资源更新 `API_IMAGE` 或 `WEB_IMAGE`。`released` 标签记录成功的镜像发布点，作为后续影响分析基线。

## 影响分析

```bash
pnpm release:changes:test
pnpm release:changes '<base-sha>' '<head-sha>'
```

`apiChanged` 与 `webChanged` 决定镜像 Job 是否运行。提交标识、镜像 digest 和构建证明用于追溯产物，应用影响仍按包依赖与构建输入判断。
