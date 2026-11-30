# AIStor 开发许可

本目录只存放本机开发所需的 AIStor 许可，不得提交真实许可文件。

1. 按 [AIStor 许可文档](https://docs.min.io/aistor/operations/licenses/) 获取免费的单节点许可。
2. 将许可保存为 `infra/compose/secrets/minio.license`。
3. 从仓库根目录执行 `pnpm infra:up`；脚本会启动 MySQL 与对象存储，并创建缺失的私有 Bucket。

`*.license` 已被 `.gitignore` 排除。Coolify 部署使用资源的文件挂载管理 AIStor 许可，S3 凭证由运行时环境变量提供。[Coolify 持久化配置](../../runbooks/coolify-single-server.md#资源与持久化)
