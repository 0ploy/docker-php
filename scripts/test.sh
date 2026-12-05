#!/bin/sh
# Smoke-tests an image the way zdev uses it: the tools as a non-root user (as
# in an agent sandbox), zpinit as PID 1 (as root, the image's user, like a
# zdev service) supervising the project's mounted services.
#   test.sh <image> <version>
# Needs docker and network (composer and git fetch from GitHub).
set -eu
image=$1 version=$2
root=$(cd "$(dirname "$0")/.." && pwd)
p=php$(echo "$version" | tr -d .)
want=$(sed -n "s/^$p-\([0-9.]*\)-r[0-9]*$/\1/p" "$root/locks/$version.txt")
[ -n "$want" ] || { echo "no $p in locks/$version.txt" >&2; exit 1; }

echo ">>> tools and extensions"
docker run --rm --user 1000:1000 -e HOME=/tmp -e WANT="$want" --entrypoint sh "$image" -euc '
  v=$(php -r "echo PHP_VERSION;")
  [ "$v" = "$WANT" ] || { echo "php reports $v, want $WANT"; exit 1; }
  missing=""
  for m in amqp apcu bcmath bz2 calendar Core ctype curl date dom exif FFI fileinfo filter ftp gd \
    gettext hash iconv igbinary imagick intl json libxml mbstring memcached msgpack mysqli mysqlnd \
    openssl pcntl pcre PDO pdo_mysql pdo_sqlite Phar posix random readline redis Reflection session \
    shmop SimpleXML soap sockets sodium SPL sqlite3 standard sysvmsg sysvsem sysvshm tokenizer xdebug \
    xml xmlreader xmlwriter xsl "Zend OPcache" zip zlib zstd; do
    php -m | grep -qx "$m" || missing="$missing $m"
  done
  [ -z "$missing" ] || { echo "missing extensions:$missing"; exit 1; }
  v=$(php -r "echo (new NumberFormatter(\"de_DE\", NumberFormatter::DECIMAL))->format(1234.5);")
  [ "$v" = "1.234,5" ] || { echo "no full ICU: de_DE formats 1234.5 as $v"; exit 1; }
  php -r "exit(xdebug_info(\"mode\") === [] ? 0 : 1);" || { echo "xdebug is not off"; exit 1; }
  XDEBUG_MODE=debug php -r "exit(in_array(\"debug\", xdebug_info(\"mode\")) ? 0 : 1);" || { echo "XDEBUG_MODE has no effect"; exit 1; }
  bash -c "a=(1 2); [[ \${#a[@]} -eq 2 ]]"
  git --version >/dev/null && curl -fsS -o /dev/null https://github.com/
  composer --version --no-ansi | grep -q "^Composer version"
  cd /tmp && git clone -q --depth 1 https://github.com/madler/zlib.git r
  mkdir app && cd app && composer require -q --no-interaction psr/log
  php -r "require \"vendor/autoload.php\"; exit(interface_exists(\"Psr\\\\Log\\\\LoggerInterface\") ? 0 : 1);"'

echo ">>> zpinit with a mounted service: php -S"
work=$(mktemp -d)
name=php-test-$$
trap 'docker rm -f "$name" >/dev/null 2>&1; rm -rf "$work"' EXIT
mkdir -p "$work/zpinit/services" "$work/app"
echo '<?php echo "hello ", PHP_VERSION;' >"$work/app/index.php"
cat >"$work/zpinit/services/10_web.toml" <<'TOML'
command = ["php", "-S", "0.0.0.0:8000", "-t", "/app"]
[ready]
command = ["curl", "-fsS", "-o", "/dev/null", "http://127.0.0.1:8000/"]
TOML
chmod -R a+rX "$work"
docker run -d --name "$name" -v "$work/zpinit:/etc/zpinit:ro" -v "$work/app:/app:ro" "$image" >/dev/null
for _ in $(seq 1 30); do
  out=$(docker exec "$name" curl -fsS http://127.0.0.1:8000/ 2>/dev/null) && break
  sleep 1
done
[ "${out:-}" = "hello $want" ] || { docker logs "$name"; echo "web service answered: ${out:-nothing}"; exit 1; }
docker exec "$name" zpctl status | grep -q web
echo "php $version ($want): ok"
