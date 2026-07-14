#!/bin/sh
set -e

# 添加跨网段路由：Office 网段流量经 int-fw(10.20.0.6) 转发
ip route add 10.30.0.0/24 via 10.20.0.6 2>/dev/null || true

# 从原始 apache2-foreground 中获取 Apache 环境变量
: "${APACHE_CONFDIR:=/etc/apache2}"
: "${APACHE_ENVVARS:=$APACHE_CONFDIR/envvars}"
if test -f "$APACHE_ENVVARS"; then
	. "$APACHE_ENVVARS"
fi

mkdir -p /var/log/apache2 /var/www/html/dvwa/hackable/uploads

# php:8.1-apache 镜像将日志链接到 stdout/stderr，替换为真实文件供 Filebeat 采集
for f in /var/log/apache2/access.log /var/log/apache2/error.log /var/log/apache2/other_vhosts_access.log; do
    [ -L "$f" ] && rm "$f"
    touch "$f"
    chmod 666 "$f"
done

exec "$@"