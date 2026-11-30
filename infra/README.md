# 镜像构建与部署运维

`infra/` 维护 API 与 Web 的 Dockerfile、Web 的 Nginx 模板、本地开发 Compose 和 Coolify 资源配置。环境变量的归属、共享引用和容器映射集中说明在 [deploy.env.example](deploy.env.example)。

- 本地 MySQL 和对象存储使用 [开发 Compose](compose/compose.dev.yml)。
- 构建、发布、Coolify 部署和服务器数据库初始化见[运维手册索引](runbooks/README.md)。

[reload-web-tls.sh](scripts/reload-web-tls.sh) 安装为 Certbot deploy hook，续期成功后校验并重载 Coolify 的 Web 容器。安装和验证步骤见[证书续期](runbooks/coolify-single-server.md#证书续期)。

凭据、许可证和业务数据保存在部署环境，示例文件只保存变量说明与非秘密默认值。
