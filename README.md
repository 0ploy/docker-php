# docker-php

PHP images for development with [zdev](https://github.com/0ploy/zdev),
the Docker-based local development environment: small, with what most
projects need, and nothing to build yourself.

```
ghcr.io/0ploy/php:8.5
```

All tags: [ghcr.io/0ploy/php](https://github.com/orgs/0ploy/packages/container/package/php)

| Tag | Points to |
|---|---|
| `8.5` | the newest build of PHP 8.5 |
| `8.5.13` | the newest build of PHP 8.5.13 |
| `8.5.13-1` | one build; never changes |
| `latest` | the newest build of the newest version |

Versions: 8.3, 8.4, 8.5. Architectures: amd64, arm64.

## What's inside

- PHP from Alpine's packages with amqp, apcu, bcmath, bz2, calendar, ctype,
  curl, dom, exif, ffi, fileinfo, ftp, gd, gettext, iconv, igbinary, imagick,
  intl, mbstring, memcached, msgpack, mysqli, OPcache, pcntl, pdo_mysql,
  pdo_sqlite, phar, posix, redis, shmop, simplexml, soap, sockets, sodium,
  sqlite3, sysv*, xml*, xsl, zip and zstd
- Xdebug, loaded but off: set `XDEBUG_MODE=debug` (or `coverage`, ...) to use it
- composer, bash, git, curl
- [zpinit](https://github.com/0ploy/zpinit) as the entrypoint

## Use with zdev

Without a command the container runs zpinit, which supervises the services in
`/etc/zpinit/services/`. Mount your project's service files there and you
need no Dockerfile. PHP's built-in web server, for example:

```toml
# .zdev/zpinit/services/10_web.toml
command = ["php", "-S", "0.0.0.0:80", "-t", "/app/public"]
```

```yaml
# .zdev/config.yaml
services:
  web:
    image: ghcr.io/0ploy/php:8.5
    volumes:
      - ${PROJECTPATH}:/app
      - ${PROJECTPATH}/.zdev/zpinit:/etc/zpinit
    routing:
      port: 80
```

With a command (`docker run ghcr.io/0ploy/php:8.5 php -v`) zpinit runs that
instead.

## Updates

The images are rebuilt when Alpine, its packages, composer or zpinit release
an update. Every build has a provenance attestation:

```
gh attestation verify oci://ghcr.io/0ploy/php:8.5 --repo 0ploy/docker-php
```

## License

The files in this repository are MIT licensed. The images contain software
under its own licenses: see [NOTICE](NOTICE).
