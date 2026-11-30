#!/usr/bin/env bash
# Certbot deploy hook，安装到 /etc/letsencrypt/renewal-hooks/deploy/easy-mes-reload。
set -Eeuo pipefail
export PATH='/usr/sbin:/usr/bin:/sbin:/bin'

[[ "${EUID}" -eq 0 ]] || { echo 'run as root' >&2; exit 1; }
[[ "${RENEWED_LINEAGE:-}" == /etc/letsencrypt/live/easy-mes ]] || exit 0

# Coolify Web 资源更换 UUID 后同步此容器名。
exec docker exec web-8er8gi4wvjd5bs0odjewpwpl sh -c 'nginx -t && nginx -s reload'
