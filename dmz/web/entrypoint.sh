#!/bin/sh
set -e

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