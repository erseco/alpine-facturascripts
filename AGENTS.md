# AGENTS.md — alpine-facturascripts

Docker image of FacturaScripts on `erseco/alpine-php-webserver` (Alpine, nginx, PHP-FPM, runit). This
repository packages FacturaScripts and does not modify it. `CLAUDE.md` only imports this file.

## Map

| Path | Purpose |
|---|---|
| `Dockerfile` | Base image, PHP extensions, FacturaScripts download and MySQL SQLite Bridge |
| `rootfs/docker-entrypoint-init.d/02-configure-facturascripts.sh` | Everything that happens on startup |
| `rootfs/usr/local/bin/` | PHP helpers: setup wizard, seed, plugin install, rebuild of dynamic classes |
| `docker-compose.test.yml`, `run_tests.sh` | Integration test: one site on MariaDB and one on SQLite |
| `.github/workflows/build.yml` | Lint, test, multi-architecture build and publication |
| `.github/workflows/sync-facturascripts-tags.yml` | Daily: looks for new FacturaScripts builds and publishes them |

The persistent data is in `/var/www/html/volume` (`MyFiles/` and `Plugins/`, linked from the web root).

## Startup order

`PRE_CONFIGURE_COMMANDS`, folders, `.htaccess`, `config.php`, `FS_PLUGINS`, rebuild of the dynamic
classes, setup wizard (`FS_INITIAL_USER`), seed (`FS_SEED_FILE`) and `POST_CONFIGURE_COMMANDS`. The
script runs on every start, also over an existing installation, so each step must be safe to repeat.

With `DB_TYPE=sqlite`, FacturaScripts still uses its MySQL engine, and the bridge in
`/opt/mysql-sqlite-bridge` takes the place of `mysqli`. Nothing loads the bridge in the other cases.

## Commands

```bash
docker compose up            # http://localhost:8080, admin / Admin1234
docker compose build --build-arg FS_VERSION=2026.41   # or stable, beta
docker compose --file docker-compose.test.yml up --exit-code-from sut --timeout 10 --build
docker run --rm -i hadolint/hadolint < Dockerfile
```

The third one is the test that CI runs. Run it after any change to the `Dockerfile` or `rootfs/`.

## Rules

- Shell scripts use `/bin/sh`: the image has no bash. Install packages with `apk`, never `apt`.
- Services run as `nobody`. `crond` has a Linux capability instead of root.
- Existing environment variables keep working. A new one goes in the `Dockerfile` if it has a
  default, in the startup script, in `docker-compose.yml` and in the README.
- PHP extensions are `php84-*` packages; the suffix has to match the base image.
- The image is built for amd64, arm/v6, arm/v7, arm64, ppc64le and s390x. Avoid binaries that exist
  for only some of them.
- No credentials in the image or the repository.

## Publishing

- A push to `main` publishes the `main` tag, built with the `stable` channel.
- A FacturaScripts version publishes its own tag and its GitHub Release. `latest` and `beta` move
  only when the workflow runs with that channel.
- The daily workflow does this on its own, so a version tag is rarely needed by hand.
