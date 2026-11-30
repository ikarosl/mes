# Runbooks

- [单机 Coolify 部署](coolify-single-server.md)拥有资源边界、网络、持久化、证书续期及部署验收步骤。
- [API/Web 镜像交付](api-image-release.md)拥有本地构建、Docker Hub 产物和 CI 镜像发布说明。
- [数据库首次初始化与演示数据](database-initialization.md)拥有镜像内 migration、system seed、管理员初始化及显式演示数据入口。

运行时变量的共享范围和容器映射见 [deploy.env.example](../deploy.env.example)，迁移前提及失败恢复边界见[迁移安全](../../packages/database/docs/migration-safety.md)。
