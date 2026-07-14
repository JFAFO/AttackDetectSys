FROM php:8.1-apache

# DVWA only needs PHP mysqli. Avoid extra apt packages to keep this build small and stable.
RUN docker-php-ext-install -j$(nproc) mysqli pdo pdo_mysql \
    && apt-get update -qq && apt-get install -y -qq --no-install-recommends iproute2 && rm -rf /var/lib/apt/lists/*

COPY dvwa /var/www/html/dvwa
COPY apache/000-default.conf /etc/apache2/sites-available/000-default.conf
COPY entrypoint.sh /entrypoint.sh

RUN mkdir -p /var/log/apache2 \
    && chmod +x /entrypoint.sh \
    && a2enmod rewrite \
    && chown -R www-data:www-data /var/www/html/dvwa \
    && chmod -R 755 /var/www/html/dvwa \
    && chmod -R 777 /var/www/html/dvwa/hackable/uploads \
    && chmod -R 777 /var/www/html/dvwa/config \
    && chmod 777 /var/log/apache2 \
    && for f in /var/log/apache2/access.log /var/log/apache2/error.log /var/log/apache2/other_vhosts_access.log; do \
         [ -L "$f" ] && rm "$f"; touch "$f"; chmod 666 "$f"; done

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
CMD ["apache2-foreground"]
