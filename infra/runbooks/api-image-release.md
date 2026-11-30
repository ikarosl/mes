# Monorepo 应用镜像交付

`main` 的 CI 全部通过后调用[镜像工作流](../../.github/workflows/cd-images.yml)，构建并推送受影响的 API／Web 镜像。共享包变更按依赖关系传播，Dockerfile、Nginx 和根构建配置也计入影响。判断实现见[发布影响分析](../../scripts/detect-release-changes.mjs)。Coolify 使用选定镜像执行部署。

## 本地构建

在仓库根目录运行对应的本地构建命令。

```bash
pnpm image:build:api
pnpm image:build:web
```

默认生成 `ikarosl/easy-mes-api` 和 `ikarosl/easy-mes-web` 的本地镜像。设置 `DOCKER_HUB_USERNAME` 可指定自己的 Docker Hub 命名空间。[API Dockerfile](../docker/api.Dockerfile) · [Web Dockerfile](../docker/web.Dockerfile)

一次构建给同一镜像添加两个标签。

- `YYYYMMDD-HHMMSSZ-<8位SHA>` 使用 Git 提交者时间的 UTC 日期和时间，以及 Git 提交 SHA 的前八位。同一提交构建 API 和 Web 会得到相同版本号。
- `latest` 指向此命名空间中该组件最近一次成功构建的镜像。

工作区有未提交改动时，版本标签使用 UTC 构建时刻并带 `-dirty` 后缀。要发布指定提交，先在干净工作区构建。

构建命令会打印两个镜像引用。手动发布时，按输出逐项推送所需的标签。下面以推送一份 API 镜像的两个标签为例。

```bash
docker push ikarosl/easy-mes-api:20261130-012345Z-a1b2c3d4
docker push ikarosl/easy-mes-api:latest
```

## CI 产物

工作流使用 `<DOCKER_HUB_USERNAME>/easy-mes-api` 和 `<DOCKER_HUB_USERNAME>/easy-mes-web`，所需 GitHub Actions secrets 为 `DOCKER_HUB_USERNAME` 与 `DOCKER_HUB_TOKEN`。

CI 使用与本地干净工作区相同的日期加短 SHA 标签和 `latest`。工作流摘要记录版本标签和镜像 digest，BuildKit provenance 与 SBOM 随镜像发布。`released` 是记录成功发布点的 Git 标签，供后续影响分析使用。

在 Coolify 对应资源填写含具体版本标签的镜像引用，或使用 `repository@sha256:...` 固定镜像内容。涉及数据库迁移的发布使用 digest。[迁移安全](../../packages/database/docs/migration-safety.md#发布前提)

## 影响分析

```bash
pnpm release:changes:test
pnpm release:changes '<base-sha>' '<head-sha>'
```

`apiChanged` 与 `webChanged` 决定镜像 Job 是否运行。提交标识、镜像 digest 和构建证明用于追溯产物，应用影响仍按包依赖与构建输入判断。
