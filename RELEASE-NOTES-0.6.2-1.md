# PG Back Web 0.6.2.1 for TOS 7

TOS 7 Docker application package (four files) for
[PG Back Web](https://github.com/eduardolat/pgbackweb). Upstream PG Back Web is
updated to **0.6.2** and runs with **PostgreSQL 18**.

## Changes

- Upgraded the upstream image from `eduardolat/pgbackweb:0.5.2` to the latest
  `eduardolat/pgbackweb:0.6.2`, a much smaller image based on a static Go binary
  and Debian 13, to address component vulnerabilities and reduce the attack
  surface.
- All services now run as non-root UID/GID `1000:1000`: the app, the embedded
  PostgreSQL database and the one-shot initializer. The initializer drops all
  Linux capabilities and exits. No container runs as root or adds
  capabilities.
- Replaced PostgreSQL `trust` authentication and the fixed connection string
  with a random internal database password generated on first start and stored
  in `DockerAppData/pgbackweb/data/pg_password` with mode `0600`. The database
  port is not published outside the private compose network.
- The backup encryption key is randomly generated on first start and stored in
  `DockerAppData/pgbackweb/data/encryption_key` with mode `0600`.
- Added `PRIVACY.md` covering data storage, retention, user rights, security
  measures, third-party service disclosure and the deletion channel.
  `config.ini.help` now points to it.
- Added license and third-party component notices for PG Back Web (AGPL-3.0),
  PostgreSQL and the components bundled in the container images.
- Updated the embedded database container to PostgreSQL 18 with password
  authentication from the generated password file.
- The package continues to declare `relation: ["docker", "DockerEngine"]`,
  top-level `x-app-meta`, absolute data paths and `8085:8085` port mapping.

## Assets

| Architecture | File | SHA-256 |
|---|---|---|
| x86_64 | `pgbackweb_x86_64.tar.gz` | `b7eb9aed247f2b3a192480ca72ec2ee645b0153c759a21ad3690f26841455aa2` |
| aarch64 | `pgbackweb_aarch64.tar.gz` | `72f32239e72878686d8980159a79b549f36ff1f0ac0010e92c652675f5764250` |

## Details

- Upstream images: `eduardolat/pgbackweb:0.6.2` and `postgres:18`
  (`linux/amd64`, `linux/arm64`)
- `application_type`: `docker`; `compose_project`: `pgbackweb`; `depend`: `["DockerEngine"]`; `relation`: `["docker", "DockerEngine"]`
- Web UI: host `8085` → container `8085`, plain HTTP
- Container users: `pgbackweb`, `pgbackweb-db` and `pgbackweb-init` all run as
  `1000:1000`
- Data:
  - `/Volume1/DockerAppData/pgbackweb/data` → `/data` (encryption key and
    generated internal database password)
  - `/Volume1/DockerAppData/pgbackweb/backups` → `/backups`
  - `/Volume1/DockerAppData/pgbackweb/pgdata` → `/var/lib/postgresql`
    (PostgreSQL 18)
- First open: create the administrator account immediately. The application is
  single-user; do not expose the port before the account is created.

## Validation

- x86_64: full direct Docker Compose lifecycle on a TOS 7.1 test environment
  with the final package: the non-root initializer exited 0, the database and
  app became healthy, `/api/v1/health` returned 200, the UI redirected to the
  first-user page and loaded with HTTP 200, the app and database ran as UID
  1000, the internal database password and encryption key were randomly
  generated with mode `0600`, and both credentials, the PostgreSQL database
  and a backup-directory probe file survived stop/start and `down`/recreate.
- aarch64: build and static validation only; no ARM hardware was available.

## Privacy

See [PRIVACY.md](PRIVACY.md) for data storage, retention, user rights, security
measures, third-party services and the deletion channel.

## License

Upstream PG Back Web is licensed under **AGPL-3.0**.
Source: <https://github.com/eduardolat/pgbackweb>. PostgreSQL is licensed under
the PostgreSQL License. This package distributes only the TOS integration
files and does not modify the upstream application.
