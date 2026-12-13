# PG Back Web 0.5.2.4 for TOS 7

TOS 7 Docker application package (four files) for [PG Back Web](https://github.com/eduardolat/pgbackweb).
Upstream images and features remain **0.5.2** and **PostgreSQL 18**.

## Changes

- The one-shot `pgbackweb-init` container now keeps ownership and permission
  initialization idempotent across stop/start and recreation. It runs with
  only `CHOWN`, `FOWNER` and `DAC_OVERRIDE`, then exits.
- It creates and sets ownership before the app and database start:
  - `/data` and `/backups` → `1000:1000`
  - `/pgdata` → `999:999`
- No manual `chown` is required. This fixes startup on installations where App
  Center creates the data directories as `root:root`.
- The app container remains `1000:1000`; the database container remains
  `999:999`.

## Assets

| Architecture | File | SHA-256 |
|---|---|---|
| x86_64 | `pgbackweb_x86_64.tar.gz` | `ab6e9942642ed91a8fca73bb6c9d17c1fe49fa4ceaf66929e1353f1bf18ea463` |
| aarch64 | `pgbackweb_aarch64.tar.gz` | `fc9fbc954dc28ffad4ec9eae6251948db823407bacc6de308decd512a6e4e6b7` |

## Details

- Upstream images: `eduardolat/pgbackweb:0.5.2` and `postgres:18`
  (`linux/amd64`, `linux/arm64`)
- `application_type`: `docker`; `compose_project`: `pgbackweb`; `depend`: `["DockerEngine"]`
- Web UI: host `8085` → container `8085`
- Container users: `pgbackweb` runs as `1000:1000`; `pgbackweb-db` runs as `999:999`
- Data:
  - `/Volume1/DockerAppData/pgbackweb/data` → `/data` (encryption key)
  - `/Volume1/DockerAppData/pgbackweb/backups` → `/backups`
  - `/Volume1/DockerAppData/pgbackweb/pgdata` → `/var/lib/postgresql` (PostgreSQL 18)
- First open: create the administrator account. The application is
  single-user; do not expose the port before the account is created.

## Validation

- x86_64: direct compose lifecycle on a TOS 7.1 test environment with the
  final package and root-owned data directories (simulating App Center):
  init container exited 0, the database and app became healthy, the health API
  returned 200, the UI redirected to the first-user/login page, and the
  encryption key survived stop/start and `down`/recreate.
- aarch64: build and static validation only; no ARM hardware was available.

## License

Upstream PG Back Web is licensed under **AGPL-3.0**.
Source: <https://github.com/eduardolat/pgbackweb>. This package distributes only
the TOS integration files and does not modify the upstream application.
