# FacturaScripts on Alpine Linux

[![Docker Pulls](https://img.shields.io/docker/pulls/erseco/alpine-facturascripts.svg)](https://hub.docker.com/r/erseco/alpine-facturascripts/)
![Docker Image Size](https://img.shields.io/docker/image-size/erseco/alpine-facturascripts)
![nginx 1.28](https://img.shields.io/badge/nginx-1.28-brightgreen.svg)
![php 8.4](https://img.shields.io/badge/php-8.4-brightgreen.svg)
![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)
![Build Status](https://img.shields.io/github/actions/workflow/status/erseco/alpine-facturascripts/build.yml?branch=main)

A lightweight FacturaScripts Docker image built on Alpine Linux. (~30MB)

Repository: https://github.com/erseco/alpine-facturascripts

## Key Features

- **Built on** the lightweight image [erseco/alpine-php-webserver](https://github.com/erseco/alpine-php-webserver)
- **Compact** Docker image size (~30MB)
- **Uses PHP 8.4 FPM** for better performance, lower CPU usage & memory footprint
- **Unattended Installation** - skip the web installer with environment variables
- **Wizard Auto-Completion** - fully configures company, models, and accounting plan on first boot
- **Seed Data Loading** - pre-populate suppliers, products, etc. from a JSON file via `FS_SEED_FILE`
- **SQLite (experimental)** - a whole FacturaScripts in one container, without a database service, for development, demos and CI
- **Automatic Plugin Installation** - install plugins on first startup via `FS_PLUGINS`
- **Automatic Cron Tasks** - hourly scheduled tasks via dcron (can be disabled)
- **Configurable** via environment variables (see Configuration section)
- **Multi-arch Support:** `amd64`, `arm/v6`, `arm/v7`, `arm64`, `ppc64le`, `s390x`
- **Optimized** to only use resources when there's traffic (by using PHP-FPM's ondemand process manager)
- **Uses runit** instead of supervisord to reduce memory footprint
- **Services run** under a non-privileged user (`nobody`) for improved security
- **Logs** are sent to container's STDOUT (`docker logs -f <container>`)
- **Extensible** via pre/post configuration hooks
- **Follows the KISS principle** (Keep It Simple, Stupid) to make it easy to understand and adjust

## What is FacturaScripts?

FacturaScripts is a free and open-source accounting and billing software for small and medium-sized businesses. It offers features like:

- Invoicing and billing
- Inventory management
- Customer and supplier management
- Reports and statistics
- Plugin system for extensibility
- Multi-company support

Learn more at [https://facturascripts.com](https://facturascripts.com)

## Important Notes

- **Change default credentials:** Always override `FS_INITIAL_USER` and `FS_INITIAL_PASS` with secure values.
- **First startup:** The first time you start the container, FacturaScripts will rebuild its dynamic classes. This may take a few seconds.
- **Database permissions:** Ensure the database user has permissions to create tables and modify the database structure.

## Usage

### From Docker Hub

```bash
docker compose up
```

Log in using the credentials defined by environment variables.

### From GHCR

```yaml
services:
  facturascripts:
    image: ghcr.io/erseco/alpine-facturascripts
    # rest of your config
```

### Running Commands as Root

In certain situations, you might need to run commands as root within your FacturaScripts container, for example, to install additional packages. You can do this using the `docker compose exec` command with the `--user root` option:

```bash
docker compose exec --user root facturascripts sh
```

## Minimal docker-compose.yml Example

Here is a minimal `docker-compose.yml` example with **unattended installation**:

```yaml
---
services:
  mariadb:
    image: mariadb:lts
    restart: unless-stopped
    environment:
      - MYSQL_ROOT_PASSWORD=facturascripts
      - MYSQL_DATABASE=facturascripts
      - MYSQL_USER=facturascripts
      - MYSQL_PASSWORD=facturascripts
    volumes:
      - mariadb_data:/var/lib/mysql

  facturascripts:
    image: erseco/alpine-facturascripts:latest
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      # Database Connection
      DB_HOST: mariadb
      DB_NAME: facturascripts
      DB_USER: facturascripts
      DB_PASSWORD: facturascripts
      # Initial Setup (for unattended installation)
      FS_INITIAL_USER: admin
      FS_INITIAL_PASS: ChangeMe123!
      FS_LANG: es_ES
      FS_TIMEZONE: Europe/Madrid
    volumes:
      - facturascripts_data:/var/www/html/volume
    depends_on:
      - mariadb

volumes:
  mariadb_data: null
  facturascripts_data: null
```

With this configuration, FacturaScripts will be **automatically installed** and ready to use. Just access `http://localhost:8080` and log in with `admin` / `ChangeMe123!`

To start the services, run:
```bash
docker compose up
```
Once the container is running, FacturaScripts will be accessible at `http://localhost:8080`.

## First Time Setup

This image supports **unattended installation**, which means FacturaScripts will be automatically configured and ready to use without manual intervention.

### Automatic Installation (Recommended)

When you provide the `FS_INITIAL_USER` and `FS_INITIAL_PASS` environment variables, the installation wizard will be completely skipped:

1. Start the container: `docker compose up`
2. Wait for the database initialization (first time only)
3. Access `http://localhost:8080` and log in with your credentials
4. **Done!** FacturaScripts is ready to use

The container automatically creates:
- Complete `config.php` with all necessary settings
- `.htaccess` file for URL rewriting
- Required folders (`MyFiles`, `MyFiles/Cache`, `Plugins`, `Dinamic`)
- Database tables and initial user

### Manual Installation

If you don't provide `FS_INITIAL_USER` and `FS_INITIAL_PASS`, the standard installation wizard will appear on first access:

1. Open your browser and navigate to `http://localhost:8080`
2. The installation wizard will guide you through:
   - Database verification (already configured via environment variables)
   - Creating an administrator user
   - Language and timezone selection
   - Initial configuration

## Configuration

You can configure the container using the following environment variables in your `docker-compose.yml` file.

### Database Connection

| Variable Name   | Description                      | Default   |
|-----------------|----------------------------------|-----------|
| `DB_TYPE`       | Database type (`mysql`, `postgresql` or [`sqlite`](#sqlite-experimental)) | `mysql`   |
| `DB_HOST`       | Database host                    | `null`    |
| `DB_PORT`       | Database port                    | `3306`    |
| `DB_USER`       | Database user                    | `null`    |
| `DB_PASSWORD`   | Database password                | `null`    |
| `DB_NAME`       | Database name                    | `null`    |

### FacturaScripts Initial Setup (Unattended Installation)

| Variable Name     | Description                           | Default     | Required for Auto-Install |
|-------------------|---------------------------------------|-------------|---------------------------|
| `FS_INITIAL_USER` | Initial admin username                | `null`      | **Yes**                   |
| `FS_INITIAL_PASS` | Initial admin password                | `null`      | **Yes**                   |
| `FS_LANG`         | Interface language (es_ES, en_EN, etc)| `es_ES`     | No                        |
| `FS_TIMEZONE`     | Timezone (e.g., Europe/Madrid, UTC)   | `UTC`       | No                        |

**Important:** To enable unattended installation, you **must** set both `FS_INITIAL_USER` and `FS_INITIAL_PASS`. If these variables are not set, the web installer will appear.

### FacturaScripts Advanced Configuration

| Variable Name           | Description                                 | Default                    |
|-------------------------|---------------------------------------------|----------------------------|
| `FS_COOKIES_EXPIRE`     | Cookie expiration time in seconds           | `31536000` (1 year)        |
| `FS_ROUTE`              | Subdirectory path if not in root            | `""` (root)                |
| `FS_DB_FOREIGN_KEYS`    | Enable foreign key constraints              | `true`                     |
| `FS_DB_TYPE_CHECK`      | Enable database type checking               | `true`                     |
| `FS_MYSQL_CHARSET`      | MySQL character set (MySQL only)            | `utf8mb4`                  |
| `FS_MYSQL_COLLATE`      | MySQL collation (MySQL only)                | `utf8mb4_unicode_520_ci`   |
| `FS_PGSQL_SSL`          | PostgreSQL SSL mode (PostgreSQL only)       | `""`                       |
| `FS_PGSQL_ENDPOINT`     | PostgreSQL endpoint (PostgreSQL only)       | `""`                       |
| `FS_DEBUG`              | Enable debug mode                           | `false`                    |
| `FS_HIDDEN_PLUGINS`     | Comma-separated list of hidden plugins      | `""`                       |
| `FS_DISABLE_RM_PLUGINS` | Disable plugin removal                      | `false`                    |
| `FS_DISABLE_ADD_PLUGINS`| Disable plugin installation                 | `false`                    |
| `FS_DISABLE_RM_USERS`   | Disable user removal                        | `false`                    |
| `FS_CODPAIS`            | Country code (ESP, DEU, FRA, etc.)          | `ESP`                      |
| `FS_COMPANY_NAME`       | Company name for auto-setup                 | `Mi Empresa`               |
| `FS_COMPANY_CIF`        | Company tax ID (CIF/NIF)                    | `""`                       |
| `FS_COMPANY_REGIMENIVA` | VAT regime (General, Simplified, etc.)      | `General`                  |
| `FS_LOAD_ACCOUNTING_PLAN` | Load default accounting plan (true/false) | `true`                     |
| `FS_SEED_FILE`          | Path to JSON seed data file                 | `""`                       |
| `FS_PLUGINS`            | Space-separated list of plugins to install  | `""`                       |

**Note about `FS_PLUGINS`:** Supports plugin names, download IDs, or full URLs. Plugins are installed only on first startup. See "Automatic Plugin Installation" section for details.

### PHP & Webserver

| Variable Name         | Description                               | Default      |
|-----------------------|-------------------------------------------|--------------|
| `APPLICATION_ENV`     | Set to `development` for debug mode       | `production` |
| `memory_limit`        | PHP memory limit                          | `512M`       |
| `upload_max_filesize` | Max size for uploaded files               | `64M`        |
| `post_max_size`       | Max size of POST data                     | `64M`        |
| `max_execution_time`  | PHP max execution time in seconds         | `300`        |

### Other Configuration Variables

| Variable Name               | Description                                       | Default       |
|-----------------------------|---------------------------------------------------|---------------|
| `PRE_CONFIGURE_COMMANDS`    | Commands to run before starting the configuration |               |
| `POST_CONFIGURE_COMMANDS`   | Commands to run after finishing the configuration |               |
| `RUN_CRON_TASKS`            | Enable/disable automatic cron tasks               | `true`        |
| `CRON_INTERVAL`             | Cron schedule expression for FacturaScripts tasks | `0 * * * *`   |

## Advanced Features

### 1. Using Different FacturaScripts Versions

Calling `docker compose build` uses the latest stable version of FacturaScripts. If you need to use a specific FacturaScripts version or the beta channel, you can specify it using the `FS_VERSION` build argument.

To use a specific version, edit the build section for the facturascripts service in your `docker-compose.yml` file:

```yaml
facturascripts:
  image: erseco/alpine-facturascripts
  build:
    context: .
    args:
      FS_VERSION: 2026.41  # Also accepts "stable" or "beta"
```

Available versions can be found at [https://facturascripts.com/descargas](https://facturascripts.com/descargas)

After changing the version, rebuild the image:
```bash
docker compose build facturascripts
```

### 2. Pre/Post Configuration Hooks

You can define commands to be executed before and after the configuration of FacturaScripts using the `PRE_CONFIGURE_COMMANDS` and `POST_CONFIGURE_COMMANDS` environment variables. These can be useful for tasks such as installing additional packages or running scripts.

```yaml
environment:
  PRE_CONFIGURE_COMMANDS: "cat /var/www/html/htaccess-sample"
  POST_CONFIGURE_COMMANDS: |
    echo 'FacturaScripts configured successfully'
    # Add any post-installation tasks here
```

### 3. Automatic Plugin Installation

This image supports **automatic plugin installation** on first startup, similar to the Omeka-S image. You can specify which plugins to install using the `FS_PLUGINS` environment variable.

#### Supported Formats

The `FS_PLUGINS` variable accepts plugins in multiple formats:

1. **Plugin Names** (mapped to download IDs):
   ```yaml
   FS_PLUGINS: "verifactu proyectos multiempresa webportal"
   ```

2. **Download IDs** (numeric):
   ```yaml
   FS_PLUGINS: "448 61 464 460"
   ```

3. **Full URLs**:
   ```yaml
   FS_PLUGINS: "https://facturascripts.com/DownloadBuild/448/stable"
   ```

4. **Mixed formats**:
   ```yaml
   FS_PLUGINS: |
     verifactu
     464
     https://custom-site.com/my-plugin.zip
   ```

#### Common Plugins

| Plugin Name       | ID  | Description                      | URL                                      |
|-------------------|-----|----------------------------------|------------------------------------------|
| `verifactu`       | 448 | VERI*FACTU compliance for Spain  | [Info](https://facturascripts.com/plugins/verifactu) |
| `proyectos`       | 61  | Project and task management      | [Info](https://facturascripts.com/plugins/Proyectos) |
| `multiempresa`    | 464 | Multi-company management         | [Info](https://facturascripts.com/plugins/multiempresa) |
| `webportal`       | 460 | Customer web portal              | [Info](https://facturascripts.com/plugins/webportal) |
| `openpaypf`       | 400 | OpenPay payment gateway          | [Info](https://facturascripts.com/plugins/openpaypf) |
| `notificaciones`  | 356 | Notifications system             | [Info](https://facturascripts.com/plugins/notificaciones) |
| `pagosonline`     | 391 | Online payments                  | [Info](https://facturascripts.com/plugins/pagosonline) |

#### Example Configuration

```yaml
services:
  facturascripts:
    image: erseco/alpine-facturascripts
    environment:
      # ... other variables ...
      FS_PLUGINS: "verifactu multiempresa"
```

#### How It Works

1. On first container startup (when no `.plugins_installed` marker exists)
2. Each plugin is downloaded from the specified source
3. Plugins are installed using FacturaScripts' `Plugins::add()` API
4. Plugins are automatically enabled using `Plugins::enable()`
5. A marker file is created to prevent reinstallation on subsequent startups
6. **If any plugin fails to install, the container startup will fail** to ensure consistency

#### Important Notes

- Plugins are only installed **once** on first startup
- To reinstall plugins, remove the `.plugins_installed` marker file from the Plugins directory
- If a plugin installation fails, the entire container startup is aborted
- Custom plugin URLs must point directly to a valid ZIP file
- All plugins must contain a valid `facturascripts.ini` file

#### Troubleshooting Plugin Installation

**Plugin not found:**
```bash
# Check available plugins at facturascripts.com
# Or use the download ID or full URL instead of the name
```

**Installation failed:**
```bash
# Check container logs
docker compose logs facturascripts

# Verify the plugin ZIP is valid
# Ensure database is accessible
# Check FS_DISABLE_ADD_PLUGINS is not set to true
```

**Reinstall plugins:**
```bash
# Remove marker file
docker compose exec facturascripts rm /var/www/html/Plugins/.plugins_installed

# Restart container
docker compose restart facturascripts
```

### 4. Company Setup (Wizard Auto-Completion)

When `FS_INITIAL_USER` is set, the container now automatically completes the FacturaScripts installation wizard, so you never see the Wizard page in the browser. This sets up the company, country defaults, all database tables, and the default accounting plan.

#### Company Configuration Variables

| Variable Name              | Description                        | Default       |
|----------------------------|------------------------------------|---------------|
| `FS_CODPAIS`               | Country code (ESP, DEU, FRA, etc.) | `ESP`         |
| `FS_COMPANY_NAME`          | Company name                       | `Mi Empresa`  |
| `FS_COMPANY_CIF`           | Company tax ID (CIF/NIF)           | `""`          |
| `FS_COMPANY_REGIMENIVA`    | VAT regime (General, Simplified)   | `General`     |
| `FS_LOAD_ACCOUNTING_PLAN`  | Load default accounting plan       | `true`        |

#### Example

```yaml
environment:
  FS_INITIAL_USER: admin
  FS_INITIAL_PASS: admin
  FS_CODPAIS: ESP
  FS_COMPANY_NAME: "Empresa Demo S.L."
  FS_COMPANY_CIF: "B12345678"
  FS_COMPANY_REGIMENIVA: General
```

With this configuration, on first startup the container will:
1. Create the admin user and set the homepage to Dashboard
2. Configure the company with the given name, CIF, and country
3. Initialize all FacturaScripts models (creates all database tables)
4. Load the default accounting plan for the selected country
5. Set country-specific defaults (tax rates, document series, etc.)

### 5. Seed Data Loading

You can pre-populate your FacturaScripts instance with suppliers, products, customers, or any model data using a JSON seed file. This is useful for development, testing, demos, and playground environments.

#### How to Use

Set the `FS_SEED_FILE` environment variable to point to a JSON file inside the container:

```yaml
environment:
  FS_SEED_FILE: /var/www/html/Plugins/MyPlugin/seed.json
```

#### JSON Format

The seed file must have a `seed` key containing model data. You can use either **model names** (exact FacturaScripts class names) or **convenience aliases**:

| Alias        | Model Name |
|--------------|------------|
| `suppliers`  | `Proveedor` |
| `products`   | `Producto`  |
| `customers`  | `Cliente`   |

```json
{
  "seed": {
    "suppliers": [
      {
        "nombre": "Telefónica S.A.",
        "cifnif": "A28015865",
        "tipoidfiscal": "CIF",
        "regimeniva": "General",
        "_unique": "cifnif"
      }
    ],
    "products": [
      {
        "referencia": "SERV-HOSTING",
        "descripcion": "Web hosting service",
        "precio": 9.99,
        "_unique": "referencia"
      }
    ]
  }
}
```

#### Duplicate Detection

Each record can include a `_unique` field that specifies which field to use for duplicate checking. If a record with the same value already exists, it is skipped. If `_unique` is not specified, the first non-empty string field is used.

#### Using Model Names Directly

You can also use FacturaScripts model class names directly as keys:

```json
{
  "seed": {
    "Proveedor": [
      {"nombre": "Acme Corp", "cifnif": "X1234567X", "_unique": "cifnif"}
    ],
    "FormaPago": [
      {"descripcion": "Wire Transfer", "codpago": "WIRE", "_unique": "codpago"}
    ]
  }
}
```

Any valid FacturaScripts Dinamic model can be used as a key.

#### Example docker-compose.yml

```yaml
services:
  facturascripts:
    image: erseco/alpine-facturascripts
    environment:
      FS_INITIAL_USER: admin
      FS_INITIAL_PASS: admin
      FS_COMPANY_NAME: "Demo Company"
      FS_SEED_FILE: /data/seed.json
    volumes:
      - ./seed.json:/data/seed.json:ro
```

### 6. Scheduled Tasks (Cron)

FacturaScripts requires a cron process for certain tasks in some plugins. While not strictly mandatory, **it is highly recommended** to run scheduled tasks.

#### How It Works

The container automatically runs a cron daemon that executes FacturaScripts scheduled tasks. By default, it runs **every hour**, but you can customize the interval using the `CRON_INTERVAL` environment variable.

The cron executes the following command:
```bash
php index.php -cron
```

#### Configuring Cron Interval

You can customize the cron schedule using the `CRON_INTERVAL` environment variable with any valid cron expression:

```yaml
environment:
  # Run every 60 seconds (every minute)
  CRON_INTERVAL: "* * * * *"
```

```yaml
environment:
  # Run every 5 minutes
  CRON_INTERVAL: "*/5 * * * *"
```

```yaml
environment:
  # Run every hour at minute 0 (default)
  CRON_INTERVAL: "0 * * * *"
```

**Common Cron Expressions:**
- `* * * * *` - Every minute (recommended for Verifactu)
- `*/5 * * * *` - Every 5 minutes
- `*/15 * * * *` - Every 15 minutes
- `0 * * * *` - Every hour (default)
- `0 */2 * * *` - Every 2 hours
- `0 0 * * *` - Daily at midnight

#### Disabling Cron Tasks

If you need to disable the cron daemon (for testing or specific deployments), set the `RUN_CRON_TASKS` environment variable to `false`:

```yaml
environment:
  RUN_CRON_TASKS: false
```

#### Manual Cron Execution

You can manually trigger the cron tasks at any time:

**From the browser:**
```
http://localhost:8080/cron
```

**From the command line:**
```bash
docker compose exec facturascripts php84 /var/www/html/index.php -cron
```

#### Verifying Cron Status

Check if the cron daemon is running:
```bash
docker compose exec facturascripts ps aux | grep crond
```

View cron logs:
```bash
docker compose logs facturascripts | grep cron
```

### 7. Manual Plugin Installation

FacturaScripts plugins can also be installed manually through the web interface:

1. Log in to your FacturaScripts installation
2. Go to **Admin Panel > Plugins**
3. Search for the plugin you want to install
4. Click "Install"

Alternatively, you can manually place plugin files in the `/var/www/html/Plugins` directory:

```bash
# Copy plugin to the container
docker cp my-plugin.zip facturascripts:/var/www/html/Plugins/

# Extract if needed
docker compose exec facturascripts unzip /var/www/html/Plugins/my-plugin.zip -d /var/www/html/Plugins/
```

### 6. Persistent Data

The container uses volumes to persist important data:

- `/var/www/html/volume/MyFiles` - Uploaded files, documents, and configuration
- `/var/www/html/volume/Plugins` - Installed plugins

**Important:** Make sure to properly back up these volumes to prevent data loss.

Example backup command:
```bash
# Backup MyFiles
docker run --rm -v alpine-facturascripts_facturascripts_volume:/data -v $(pwd):/backup alpine tar czf /backup/facturascripts-backup-$(date +%Y%m%d).tar.gz -C /data .

# Backup database
docker compose exec mariadb mysqldump -u facturascripts -pfacturascripts facturascripts > facturascripts-db-$(date +%Y%m%d).sql
```

## Supported Databases

FacturaScripts supports the following databases:

- MySQL / MariaDB (recommended)
- PostgreSQL

To use PostgreSQL, change the `DB_TYPE` environment variable to `postgresql` and adjust the connection parameters accordingly.

### SQLite (experimental)

> [!WARNING]
> For development, demos and CI only. FacturaScripts supports MySQL/MariaDB and PostgreSQL, and SQLite allows a single writer at a time.

With `DB_TYPE: sqlite`, FacturaScripts keeps its data in a SQLite file in the volume, so one container is all you need:

```bash
docker run -d -p 8080:8080 \
  -e DB_TYPE=sqlite \
  -e FS_INITIAL_USER=admin \
  -e FS_INITIAL_PASS=Admin1234 \
  -v facturascripts_data:/var/www/html/volume \
  erseco/alpine-facturascripts
```

How it works:

- FacturaScripts has no SQLite support of its own, and the image does not change its code. It uses its MySQL engine, and [MySQL SQLite Bridge](https://github.com/erseco/mysql-sqlite-bridge) takes the place of PHP's `mysqli` extension, for the plugins too. With MySQL, MariaDB or PostgreSQL the image uses PHP's own extensions.
- The file is `/var/www/html/volume/db/facturascripts.sqlite`. `DB_SQLITE_PATH` changes it, always inside `/var/www/html/volume/db`, which nginx does not serve.
- `DB_HOST`, `DB_PORT`, `DB_NAME` and `DB_USER` are ignored. FacturaScripts uses `DB_PASSWORD` as a secret, also to recover the password of a user from the login page. If it is empty, each site gets a random one, in `volume/db/.db_password`. `FS_PLUGINS`, `FS_SEED_FILE` and the cron tasks work as usual.

Limitations: it needs a 64-bit platform (not `arm/v6` nor `arm/v7`), there is no migration between SQLite and the other databases, and some answers are not the ones of MySQL. See the [known differences](https://github.com/erseco/mysql-sqlite-bridge/blob/main/docs/known-differences.md).

## Security Considerations

- **Change default passwords:** Always change the default database passwords in production environments.
- **Use HTTPS:** For production deployments, use a reverse proxy (like nginx or Traefik) with SSL/TLS certificates.
- **Regular backups:** Implement a backup strategy for both the database and the volume data.
- **Keep updated:** Regularly update to the latest FacturaScripts version to get security patches.

## Maintenance Tips

### Install Additional Alpine Packages (as root)

```bash
docker compose exec --user root facturascripts sh -c "apk update && apk add nano"
```

### Access FacturaScripts Logs

```bash
docker compose logs -f facturascripts
```

### Manual Database Rebuild

If you need to manually rebuild FacturaScripts dynamic classes:

```bash
# Access the rebuild endpoint
curl "http://localhost:8080/deploy?action=rebuild&token=$(docker compose exec facturascripts grep -o 'token=[^"]*' /var/www/html/Core/Controller/Deploy.php | cut -d'=' -f2 | head -1)"
```

### Clear Cache

```bash
docker compose exec facturascripts rm -rf /var/www/html/MyFiles/Cache/*
```

### Database Console Access

```bash
# MySQL/MariaDB
docker compose exec mariadb mysql -u facturascripts -pfacturascripts facturascripts

# PostgreSQL
docker compose exec postgres psql -U facturascripts -d facturascripts
```

## Troubleshooting

### FacturaScripts shows a database connection error

Make sure the database container is running and the environment variables are correctly set. You can check the logs:

```bash
docker compose logs facturascripts
docker compose logs mariadb
```

### Permission errors

The container runs as the `nobody` user for security. If you encounter permission issues, ensure the volumes have the correct permissions.

### Installation wizard doesn't appear

If the database is already configured, FacturaScripts will skip the installation wizard. Check if there's an existing `config.php` file in the root directory (`/var/www/html/config.php`).

### Error: Class "FacturaScripts\Dinamic\Model\..." not found

This error occurs when FacturaScripts needs to rebuild its dynamic classes. Access the rebuild endpoint:

```bash
curl "http://localhost:8080/deploy?action=rebuild"
```

Or restart the container:

```bash
docker compose restart facturascripts
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Acknowledgments

- Based on [erseco/alpine-php-webserver](https://github.com/erseco/alpine-php-webserver)
- FacturaScripts by [FacturaScripts](https://facturascripts.com)

---

## About

FacturaScripts docker image based on Alpine Linux.

**Docker Hub:** [hub.docker.com/r/erseco/alpine-facturascripts](https://hub.docker.com/r/erseco/alpine-facturascripts)

### Topics
- `docker`
- `nginx`
- `lightweight`
- `alpine`
- `accounting`
- `billing`
- `facturascripts`
- `erp`
- `php8`

### Resources
- 📖 [README](README.md)
- 📜 [License: MIT](LICENSE)
- 🐛 [Issues](https://github.com/erseco/alpine-facturascripts/issues)
- 🔀 [Pull Requests](https://github.com/erseco/alpine-facturascripts/pulls)
