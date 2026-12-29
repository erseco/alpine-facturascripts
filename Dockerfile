# MySQL SQLite Bridge, for DB_TYPE=sqlite. Each build has the latest 0.3: Docker keeps this stage
# until the list of versions of Packagist changes. It is only PHP, so it is installed once, on
# the machine that builds, for every platform.
FROM --platform=$BUILDPLATFORM composer:2 AS mysql-sqlite-bridge
WORKDIR /app
ADD https://repo.packagist.org/p2/erseco/mysql-sqlite-bridge.json /tmp/versions.json
RUN composer require --no-interaction --no-progress --ignore-platform-reqs "erseco/mysql-sqlite-bridge:^0.3"

# Use a floating base image tag to pick up PHP security updates on rebuilds.
FROM ghcr.io/erseco/alpine-php-webserver:3.25-php84

LABEL maintainer="Ernesto Serrano <info@ernesto.es>"

LABEL org.opencontainers.image.source="https://github.com/erseco/alpine-facturascripts" \
      org.opencontainers.image.licenses="MIT" \
      org.opencontainers.image.title="Alpine FacturaScripts"

# Install system dependencies as root
USER root
SHELL ["/bin/ash", "-eo", "pipefail", "-c"]
RUN apk add --no-cache \
    unzip jq netcat-openbsd \
    php84-bcmath \
    php84-ctype \
    php84-dom \
    php84-gd \
    php84-gmp \
    php84-intl \
    php84-mysqli \
    php84-pdo \
    php84-pdo \
    php84-pdo_mysql \
    php84-pdo_pgsql \
    php84-pdo_sqlite \
    php84-pgsql \
    php84-soap \
    php84-tokenizer \
    php84-xml \
    php84-xmlreader \
    php84-xmlwriter \
    php84-zip \
    dcron \
    libcap && \
# Install the latest Composer version compatible with the selected PHP version
    curl -sS https://getcomposer.org/installer | php84 -d allow_url_fopen=1 && \
    mv composer.phar /usr/local/bin/composer && \
    chmod +x /usr/local/bin/composer && \
# Clean APK cache
    rm -rf /var/cache/apk/*

# FacturaScripts version (for example 2026.41), or the "stable"/"beta" channel
ARG FS_VERSION=stable

# Default environment variables
ENV APPLICATION_ENV=production \
    memory_limit=512M \
    upload_max_filesize=64M \
    post_max_size=64M \
    max_execution_time=300 \
    HOME=/tmp \
    FS_VERSION=${FS_VERSION}

# Download FacturaScripts from its official build service. Unlike GitHub Releases,
# this service exposes the real stable/beta channels and keeps versioned builds.
RUN set -x && \
    FS_VERSION="${FS_VERSION#v}" && \
    if [ "$FS_VERSION" = "latest" ]; then FS_VERSION="stable"; fi && \
    FS_URL="https://facturascripts.com/DownloadBuild/1/${FS_VERSION}" && \
    echo "Downloading FacturaScripts from: $FS_URL" && \
    curl -fsSL -o /tmp/facturascripts.zip "$FS_URL" && \
    unzip -q /tmp/facturascripts.zip -d /tmp/ && \
    rm -f /tmp/facturascripts.zip && \
    rm -rf /var/www/html/* && \
    mv /tmp/facturascripts/* /tmp/facturascripts/.[!.]* /var/www/html/ 2>/dev/null || true && \
    rm -rf /tmp/facturascripts && \
    \
    # Create the volume structure for persistent data
    mkdir -p /var/www/html/volume/MyFiles/Cache /var/www/html/volume/Plugins && \
    rm -rf /var/www/html/MyFiles /var/www/html/Plugins && \
    ln -s volume/MyFiles /var/www/html/MyFiles && \
    ln -s volume/Plugins /var/www/html/Plugins && \
    chown -R nobody:nobody /var/www/html && \
    \
    # Verify that the download and extraction was successful
    test -f /var/www/html/vendor/autoload.php || \
      (echo "ERROR: vendor/autoload.php not found. FacturaScripts build '${FS_VERSION}' may not exist." && exit 1)

# Without DB_TYPE=sqlite nothing loads it (see 02-configure-facturascripts.sh)
COPY --from=mysql-sqlite-bridge /app/vendor/erseco/mysql-sqlite-bridge /opt/mysql-sqlite-bridge

# Copy custom entrypoint scripts
COPY --chown=nobody rootfs/ /

# Configure crond to run as nobody user
# crond needs root, so set capabilities on dcron binary
# https://github.com/inter169/systs/blob/master/alpine/crond/README.md
RUN chown nobody:nobody /usr/sbin/crond && \
    setcap cap_setgid=ep /usr/sbin/crond

# Switch to non-privileged user
USER nobody

HEALTHCHECK --interval=30s --timeout=5s --retries=10 CMD curl -fsS http://127.0.0.1:8080/ >/dev/null || exit 1
