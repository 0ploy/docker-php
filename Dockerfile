# PHP from Alpine's packages, with the extensions most projects need, Xdebug
# (loaded, off until XDEBUG_MODE says otherwise), composer, bash, git, curl
# and zpinit as the entrypoint. Built by scripts/build.sh with the pins from
# pins.env; the installed packages must match locks/<version>.txt.
ARG ALPINE_IMAGE
ARG ZPINIT_IMAGE

FROM ${ZPINIT_IMAGE} AS zpinit

FROM ${ALPINE_IMAGE}
ARG PHP
ARG COMPOSER_VERSION
ARG COMPOSER_SHA256
ARG VERIFY=1

RUN --mount=type=bind,source=locks,target=/tmp/locks <<'EOF'
set -eu
p=php$(echo "$PHP" | tr -d .)
ext="bcmath bz2 calendar ctype curl dom exif ffi fileinfo ftp gd gettext iconv
  intl mbstring mysqli mysqlnd openssl pcntl pdo pdo_mysql pdo_sqlite phar posix
  session shmop simplexml soap sockets sodium sqlite3 sysvmsg sysvsem sysvshm
  tokenizer xml xmlreader xmlwriter xsl zip"
pecl="amqp apcu igbinary imagick memcached msgpack redis xdebug zstd"
# OPcache is part of PHP itself from 8.5 on.
[ "$PHP" = 8.3 ] || [ "$PHP" = 8.4 ] && ext="$ext opcache"
pkgs="bash ca-certificates curl git icu-data-full $p"
for e in $ext; do pkgs="$pkgs $p-$e"; done
for e in $pecl; do pkgs="$pkgs $p-pecl-$e"; done
apk upgrade --no-cache
apk add --no-cache $pkgs
[ -e /usr/bin/php ] || ln -s "$p" /usr/bin/php

if [ "$VERIFY" = 1 ]; then
  apk info -v 2>/dev/null | sort >/tmp/installed
  diff -u "/tmp/locks/$PHP.txt" /tmp/installed || {
    echo "the installed packages differ from locks/$PHP.txt" >&2; exit 1; }
  rm /tmp/installed
fi

# Xdebug is loaded but does nothing until XDEBUG_MODE (or xdebug.mode) asks.
ini=$(grep -l xdebug.so /etc/$p/conf.d/*.ini)
sed -i 's/^;\s*zend_extension/zend_extension/' "$ini"
echo 'xdebug.mode=off' >>"$ini"

wget -q -O /usr/local/bin/composer "https://getcomposer.org/download/$COMPOSER_VERSION/composer.phar"
echo "$COMPOSER_SHA256  /usr/local/bin/composer" | sha256sum -c -s
chmod 755 /usr/local/bin/composer
EOF

COPY --from=zpinit /usr/local/bin/zpinit /usr/local/bin/zpctl /usr/local/bin/

ENV COMPOSER_HOME=/tmp/composer COMPOSER_CACHE_DIR=/tmp/composer-cache
ENTRYPOINT ["zpinit"]
