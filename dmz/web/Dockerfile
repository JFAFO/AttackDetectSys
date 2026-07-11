FROM php:8.1-apache

# DVWA only needs PHP mysqli. Avoid extra apt packages to keep this build small and stable.
RUN docker-php-ext-install -j$(nproc) mysqli

COPY dvwa /var/www/html/dvwa
COPY apache/000-default.conf /etc/apache2/sites-available/000-default.conf
COPY entrypoint.sh /entrypoint.sh

RUN chmod +x /entrypoint.sh \
    && a2enmod rewrite \
    && chown -R www-data:www-data /var/www/html/dvwa \
    && chmod -R 755 /var/www/html/dvwa \
    && chmod -R 777 /var/www/html/dvwa/hackable/uploads \
    && chmod -R 777 /var/www/html/dvwa/config

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
CMD ["apache2-foreground"]
