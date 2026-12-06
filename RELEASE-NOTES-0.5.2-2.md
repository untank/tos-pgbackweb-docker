# PG Back Web 0.5.2-2 for TOS 7

TOS 7 Docker application package (four files) for [PG Back Web](https://github.com/eduardolat/pgbackweb).

Documentation revision: expanded the app-center descriptions with backup,
restore, storage and encryption details, rewrote the important notes, and
updated the publisher to `Lesmor`. The upstream images and features are
unchanged.

## Assets

| Architecture | File | SHA-256 |
|---|---|---|
| x86_64 | `pgbackweb_x86_64.tar.gz` | `65885a96c93a86d57c0a641207627a591213f4d5cc860e5b55a742e89ea49eee` |
| aarch64 | `pgbackweb_aarch64.tar.gz` | `baf84c58958d30567bf2bac12d46f09541fb7ee675581b603d90119a6b1e7f09` |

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

- x86_64: TOS 7.1.0498-beta, App Center 1.1.0012. Direct `docker compose`
  validation with the package above: both containers healthy, health API HTTP
  200, root HTTP 302, process users 1000/999, and the generated encryption key
  persisted across a restart. Test containers, data and images were removed
  after validation.
- aarch64: build and static validation only; no ARM hardware was available.

## License

Upstream PG Back Web is licensed under **AGPL-3.0**. Source:
<https://github.com/eduardolat/pgbackweb>. This package distributes only the
TOS integration files and does not modify the upstream application.
