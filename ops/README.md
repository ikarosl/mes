# 运维入口

`ops/` 维护 Coolify 部署、镜像交付和数据库初始化的操作说明。Dockerfile、Compose 模板和 Nginx 模板由 `infra/` 维护。环境变量的归属、共享引用和容器映射统一注释在 [deploy.env.example](deploy.env.example)。

- [单机 Coolify 部署](runbooks/coolify-single-server.md)
- [API/Web 镜像交付](runbooks/api-image-release.md)
- [数据库首次初始化与演示数据](runbooks/database-initialization.md)

[reload-web-tls.sh](scripts/reload-web-tls.sh) 安装为 Certbot deploy hook，续期成功后校验并重载 Coolify 的 Web 容器。安装和验证步骤见[证书续期](runbooks/coolify-single-server.md#证书续期)。

凭据、许可证和业务数据保存在部署环境，示例文件只保存变量说明与非秘密默认值。
