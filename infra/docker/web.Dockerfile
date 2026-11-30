# syntax=docker/dockerfile:1.7
FROM node:22-alpine AS build
RUN corepack enable
WORKDIR /app
COPY . .
RUN pnpm install --frozen-lockfile && pnpm --filter @company/admin-web build

FROM nginx:1.27-alpine AS runtime
# 构建时只保存模板和默认值，实际端口由 Compose 在创建容器时传入。
ENV API_PORT=3000 \
    HTTPS_PORT=8091 \
    NGINX_ENVSUBST_FILTER="^(API_PORT|TLS_SERVER_NAME|HTTPS_PORT)$"
COPY infra/nginx/default.conf.template /etc/nginx/templates/default.conf.template
COPY --from=build /app/apps/admin-web/dist /usr/share/nginx/html
# 官方入口按 API 端口和公网 TLS 配置渲染模板，证书由运行环境挂载。
# 只替换上面指定的环境变量，保留模板中的 $uri、$host 等 Nginx 请求变量。
# Nginx 固定监听 HTTP 80 和 HTTPS 443，宿主机端口由部署配置决定。
EXPOSE 80 443
