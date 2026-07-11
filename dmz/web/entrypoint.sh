#!/bin/sh
set -e

mkdir -p /var/log/apache2 /var/www/html/dvwa/hackable/uploads
chown -R www-data:www-data /var/www/html/dvwa /var/log/apache2
chmod -R 777 /var/www/html/dvwa/hackable/uploads

touch /var/log/apache2/access.log /var/log/apache2/error.log
chown www-data:www-data /var/log/apache2/access.log /var/log/apache2/error.log

exec "$@"
