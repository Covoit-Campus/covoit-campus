FROM php:8.4-apache

# Bibliothèques système + extensions PHP utiles à Laravel
RUN apt-get update && apt-get install -y --no-install-recommends \
        git unzip libzip-dev libicu-dev libjpeg62-turbo-dev libpng-dev libwebp-dev \
    # gd : redimensionner et compresser les photos de profil (TS14)
    && docker-php-ext-configure gd --with-jpeg --with-webp \
    && docker-php-ext-install pdo_mysql zip intl bcmath opcache gd \
    && a2enmod rewrite \
    && rm -rf /var/lib/apt/lists/*

# Photos de profil jusqu'a 5 Mo (TS14) : php coupe a 2 Mo par defaut
RUN printf "upload_max_filesize=6M\npost_max_size=8M\n" > /usr/local/etc/php/conf.d/uploads.ini

# Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Apache sert le dossier public/ de Laravel
ENV APACHE_DOCUMENT_ROOT=/var/www/html/public
RUN sed -ri -e 's!/var/www/html!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/sites-available/*.conf \
    && sed -ri -e 's!/var/www/!${APACHE_DOCUMENT_ROOT}!g' /etc/apache2/apache2.conf /etc/apache2/conf-available/*.conf

WORKDIR /var/www/html