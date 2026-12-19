# PG Back Web for TOS 7 · Docker application

TOS 7 Docker application package for PG Back Web 0.6.2 (package version
`0.6.2.1`). App Center installs the package through DockerEngine and runs the
upstream `eduardolat/pgbackweb:0.6.2` and `postgres:18` images.

PG Back Web is a self-hosted PostgreSQL backup manager. From a web interface
you can schedule and run backups for multiple databases, restore or download
them, keep copies on local disk or S3-compatible storage, review execution logs
and health checks, send webhook notifications and protect dumps with PGP
encryption.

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
- `depend`: `["DockerEngine"]`; `relation`: `["docker", "DockerEngine"]`
- Web UI: `x-app-meta.web` port `8085`, protocol `http`
- Data: `/Volume1/DockerAppData/pgbackweb/{data,backups,pgdata}`
- A one-shot non-root `pgbackweb-init` container prepares the data directories
  and generates the internal database password before the app and database
  start
- The app, database and initializer containers all run as `1000:1000`

## Requirements

- TOS 7.1, x86_64 (`amd64`) or aarch64 (`arm64`)
- DockerEngine installed and enabled in App Center
- Port `8085` free
- Docker daemon able to pull `eduardolat/pgbackweb:0.6.2` and `postgres:18`

## Security defaults

- No service runs as root. The app, PostgreSQL and the one-shot initializer
  all run as `1000:1000`; the initializer drops all capabilities and exits.
- The internal PostgreSQL password is randomly generated on first start and
  stored in `/Volume1/DockerAppData/pgbackweb/data/pg_password` with mode
  `0600`. The database uses password authentication and its port is not
  published.
- The backup encryption key is randomly generated on first start and stored in
  `DockerAppData/pgbackweb/data/encryption_key` with mode `0600`.
- No privileged mode, no host networking, no added capabilities, and container
  logs are rotated.
- The web UI is plain HTTP. Use a TLS-terminating reverse proxy before exposing
  it to untrusted networks, and create the first administrator account
  immediately after installation. PG Back Web is single-user.

## Data

- `/Volume1/DockerAppData/pgbackweb/data` — encryption key and generated
  internal database password
- `/Volume1/DockerAppData/pgbackweb/backups` — locally stored backups
- `/Volume1/DockerAppData/pgbackweb/pgdata` — embedded PostgreSQL 18 metadata

Back up the data and backups directories before uninstalling or reinstalling.

## Build

```bash
./build.sh x86_64
# -> dist/pgbackweb_x86_64.tar.gz

./build.sh aarch64
# -> dist/pgbackweb_aarch64.tar.gz
```

`build.sh` validates the four-file archive, `config.ini`, 26-locale lang, SVG
icon, and compose rules (fixed image tags, non-root users, healthchecks,
absolute data paths, `x-app-meta`, runtime-generated credentials).

## Install

Docker applications are installed by App Center from the online package. For
local functional validation, extract the package and start it directly:

```bash
cd <package-dir> && docker compose up -d
```

The one-shot `pgbackweb-init` container creates the data directories and
generates the internal database password automatically. All containers run as
UID/GID `1000:1000`.

Open `http://<NAS-IP>:8085` and create the first user immediately. PG Back Web
is single-user; do not leave the port exposed before the first user exists.

## Lifecycle

- App Center manages compose pull/create/start and uninstall.
- Docker applications do **not** support in-place upgrade; uninstall and
  reinstall with the same data directories to retain data.
- A normal uninstall (`clean=false`) keeps the data directories. Choosing the
  data-removal option (`clean=true`) removes the app data tree; back up first.
- To remove all configuration and user data manually, remove
  `/Volume1/DockerAppData/pgbackweb`.

## Privacy

See [PRIVACY.md](PRIVACY.md) for data storage, retention, user rights, security
measures, third-party service disclosure and the deletion channel. The
third-party disclosure lists the endpoints contacted, the data sent and the
destination or region of transfer for Docker Hub, user-configured PostgreSQL
servers, S3-compatible storage and webhook endpoints. The package itself sends
no telemetry.

## Validation

- x86_64: direct Docker Compose deployment on TOS 7.1 with the final package:
  the non-root initializer exited 0, the database and app became healthy,
  `/api/v1/health` returned 200, the UI redirected to the first-user page and
  loaded with HTTP 200, the app and database ran as UID 1000, the internal
  database password and encryption key were randomly generated with mode
  `0600`, and both credentials, the PostgreSQL database and a probe file in
  backups survived stop/start and `down`/recreate.
- aarch64: built and statically validated; no ARM hardware install was
  performed.

## License notices

- PG Back Web is licensed under the GNU Affero General Public License v3.0
  (AGPL-3.0). Upstream: <https://github.com/eduardolat/pgbackweb>
- The full AGPL-3.0 license text is included in this repository as `LICENSE`.
- This TOS integration repository is licensed under AGPL-3.0.
- PostgreSQL is licensed under the PostgreSQL License.
- Container images include Debian Linux packages, Go runtime components and
  other third-party software under their respective licenses.
- PG Back Web and its name and logo remain subject to the upstream project's
  terms. This package is an independent integration.
