#!/bin/sh
set -e

mkdir -p /var/log/oa
touch /var/log/oa/access.log /var/log/oa/app.log

exec "$@"
