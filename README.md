# PG Back Web for TOS 7 · Docker application

TOS 7 Docker application package for PG Back Web 0.5.2 (package version
`0.5.2-1`). App Center installs the package through DockerEngine and runs the
upstream `eduardolat/pgbackweb:0.5.2` and `postgres:18` images.

## Package

The submission archive contains exactly four files:

```text
pgbackweb_<arch>.tar.gz
├── config.ini
├── pgbackweb.lang
├── pgbackweb.svg
└── docker-compose.yml
```

- `application_type`: `docker`
- `compose_project`: `pgbackweb`
- `depend`: `["DockerEngine"]`
- Web UI: `x-app-meta.web` port `8085`, protocol `http`
- Data: `/Volume1/DockerAppData/pgbackweb/{data,backups,pgdata}`
- Containers run as `1000:1000` and `999:999`

## Requirements

- TOS 7.1, x86_64 (`amd64`) or aarch64 (`arm64`)
- DockerEngine installed and enabled in App Center
- Port `8085` free
- Docker daemon able to pull `eduardolat/pgbackweb:0.5.2` and `postgres:18`

## Build

```bash
./build.sh x86_64
# -> dist/pgbackweb_x86_64.tar.gz

./build.sh aarch64
# -> dist/pgbackweb_aarch64.tar.gz
```

`build.sh` validates the four-file archive, `config.ini`, 26-locale lang, SVG
icon, and compose rules (fixed image tags, non-root users, healthchecks,
absolute data paths, `x-app-meta`).

## Install

Docker applications are installed by App Center from the online package; the
local `/app/install/manual` path does not support Docker applications. For
local functional validation, extract the package and start it directly:

```bash
mkdir -p /Volume1/DockerAppData/pgbackweb/{data,backups,pgdata}
chown -R 1000:1000 /Volume1/DockerAppData/pgbackweb/data \
                   /Volume1/DockerAppData/pgbackweb/backups
chown -R 999:999  /Volume1/DockerAppData/pgbackweb/pgdata
cd <package-dir> && docker compose up -d
```

Open `http://<NAS-IP>:8085` and create the first user immediately. PG Back Web
is single-user; do not leave the port exposed before the first user exists.

## Lifecycle

- App Center manages compose pull/create/start and uninstall.
- Docker applications do **not** support in-place upgrade; uninstall and
  reinstall with the same data directories to retain data.
- `clean=true` uninstall removes the app data tree; back up first.

## Validation

- x86_64: direct Docker Compose deployment on TOS `7.1.0498-beta` (Docker
  `29.4.0`, Compose `5.1.2`); migrations completed, containers healthy,
  `/api/v1/health` returns `{"server_healthy":true}`, UI redirects to the
  first-user/login page.
- aarch64: built and statically validated; no ARM hardware install was
  performed.

## Notes

- No privileged mode, no host network; container images use fixed tags.
- Upstream license: **AGPL-3.0**. Keep `LICENSE` and publish any packaging
  changes.

## License

AGPL-3.0. Upstream: <https://github.com/eduardolat/pgbackweb>.
