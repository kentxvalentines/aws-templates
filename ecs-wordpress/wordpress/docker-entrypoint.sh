#!/bin/sh
set -e

# Install dependencies for WP-CLI and database checks
apk add --no-cache curl

# Install WP-CLI
curl -o /tmp/wp-cli.phar https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar
chmod +x /tmp/wp-cli.phar
mv /tmp/wp-cli.phar /usr/local/bin/wp


# if command starts with an option, prepend php-fpm
if [ "${1:0:1}" = '-' ]; then
    set -- php-fpm "$@"
fi

if [ "$1" = 'php-fpm' ]; then
    if [ -f /mnt/config/php/php.ini ]; then
        echo "Custom php.ini found, copying to /usr/local/etc/php/conf.d/custom.ini"
        cp /mnt/config/php/php.ini /usr/local/etc/php/conf.d/custom.ini
    fi

    if [ ! -f /var/www/html/wp-config.php ]; then
        echo "wp-config.php not found, copying sample"
        cp /var/www/html/wp-config-sample.php /var/www/html/wp-config.php
    fi


    if ! wp core is-installed --allow-root; then
        echo "WordPress not installed, installing..."
        wp core install --allow-root \
            --url="$WORDPRESS_URL" \
            --title="$WORDPRESS_TITLE" \
            --admin_user="$WORDPRESS_ADMIN_USER" \
            --admin_password="$WORDPRESS_ADMIN_PASSWORD" \
            --admin_email="$WORDPRESS_ADMIN_EMAIL"
    else
        echo "WordPress already installed"
    fi
fi

exec "$@"
