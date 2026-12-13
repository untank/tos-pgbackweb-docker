# PG Back Web 0.5.2.3 for TOS 7

TOS 7 Docker application package (four files) for [PG Back Web](https://github.com/eduardolat/pgbackweb).
Upstream images and features remain **0.5.2** and **PostgreSQL 18**.

## Changes

- Added a one-shot `pgbackweb-init` container that creates the data
  directories and sets ownership before the app and database start:
  - `/data` and `/backups` → `1000:1000`
  - `/pgdata` → `999:999`
- This fixes startup on installations where App Center creates the data
  directories as `root:root`, which previously caused the containers to fail
  with permission errors.
- The init container runs only once as root with `cap_drop: [ALL]` and
  `cap_add: [CHOWN]`, then exits. The app and database containers remain
  non-root (`1000:1000` and `999:999`).
- No manual `chown` is required before starting the package.

## Assets

| Architecture | File | SHA-256 |
|---|---|---|
| x86_64 | `pgbackweb_x86_64.tar.gz` | `8a9650cba54ca454cab3e064fd654ab7e76b4c6279263d79c688733e03b869e8` |
| aarch64 | `pgbackweb_aarch64.tar.gz` | `e2870dd2dd2597c9e6164846bdd847750e7e2d9899377588b7503e29bff2dd2e` |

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
