# PG Back Web Privacy Policy

Effective date: 2026-12-19

This privacy policy describes the TOS 7 application package **PG Back Web**
(`pgbackweb`). It covers the integration files in this repository and the
container configuration they deploy. PG Back Web itself is an upstream
open-source project; its own documentation and privacy practices also apply.

## 1. Scope

The application package runs PG Back Web (`eduardolat/pgbackweb:0.6.2`) in a
non-root container, an embedded PostgreSQL 18 database in a second non-root
container, and a one-shot non-root initializer that prepares the data
directories and a random database password. All three run as UID/GID
`1000:1000`. The package itself does not operate a remote service, does not
include analytics or telemetry, and does not send application data to the
publisher or to TerraMaster.

## 2. Data stored by the application

PG Back Web stores the following data in the application data directories on
the NAS:

- `/Volume1/DockerAppData/pgbackweb/pgdata`: the embedded PostgreSQL 18
  metadata database, including the administrator account, database connection
  definitions and credentials entered by the user, backup schedules, job
  history and logs;
- `/Volume1/DockerAppData/pgbackweb/data`: the encryption key
  (`encryption_key`, mode `0600`) and the randomly generated internal database
  password (`pg_password`, mode `0600`), both generated on first start;
- `/Volume1/DockerAppData/pgbackweb/backups`: backup files created for local
  storage, which can contain database dumps and other sensitive data;
- container logs managed by Docker with the configured `json-file` rotation
  (`max-size=10m`, `max-file=3`).

The data stays on the NAS. It is not uploaded to the publisher.

## 3. Retention

Data is retained until the user deletes it. The application does not apply a
default retention period to backups or metadata and does not create backups
outside the configured storage. Backups are the user's responsibility.

## 4. User rights and deletion channel

The user can:

- view, create, restore, download and delete backups through the PG Back Web
  web interface;
- delete database connections, schedules and job records through the web
  interface;
- change the administrator password with the application's password tool or
  web interface;
- delete individual backup files or all stored data by editing the data
  directories;
- remove all configuration and user data by removing
  `/Volume1/DockerAppData/pgbackweb`, or by uninstalling the application and
  choosing to delete data (`clean=true`).

A normal uninstall (`clean=false`) intentionally retains the data directory so
that backups and configuration survive uninstall and reinstall. To remove
everything, choose the data-removal option during uninstall or remove
`/Volume1/DockerAppData/pgbackweb` manually.

To request information about this policy, open an issue at:

<https://github.com/untank/tos-pgbackweb-docker/issues>

## 5. Security measures

- The PG Back Web container, the embedded PostgreSQL container and the
  one-shot `pgbackweb-init` container all run as UID/GID `1000:1000`. No
  service in the package runs as root, and the initializer drops all
  capabilities.
- The internal database password is randomly generated on first start and
  stored in `/Volume1/DockerAppData/pgbackweb/data/pg_password` with mode
  `0600`. The database uses password authentication; its port is not published
  outside the private compose network.
- The backup encryption key is randomly generated on first start and stored in
  `/Volume1/DockerAppData/pgbackweb/data/encryption_key` with mode `0600`.
- The container does not use privileged mode, host networking or added Linux
  capabilities.
- The web UI is plain HTTP on host port `8085`. Use a TLS-terminating reverse
  proxy before exposing it to untrusted networks, and create the first
  administrator account immediately after installation. PG Back Web is
  single-user.
- The user is responsible for the administrator password, target database
  credentials, S3 credentials, webhook URLs and reverse proxy configuration.

## 6. Third-party services and API disclosure

The package itself does not call third-party APIs by default and does not send
telemetry. The following interactions can occur when DockerEngine installs the
package or when the user configures PG Back Web features. They are listed with
the endpoint contacted, the data sent and the destination or region of
transfer:

| Service / endpoint | When it is contacted | Data sent | Destination / region |
|---|---|---|---|
| Docker Hub: `registry-1.docker.io`, `auth.docker.io`, `production.cloudflare.docker.com` | Container image pull when the package is installed or recreated by DockerEngine | Standard registry request metadata (for example IP address, user agent and requested image tag) | Docker Hub infrastructure and global CDN; region depends on the user's network |
| PostgreSQL database servers configured by the user | The user tests a connection, creates a backup, restores or downloads a backup | Connection credentials, connection parameters, SQL queries, metadata inspection requests and database dumps produced by `pg_dump` | The database server address configured by the user, in that server's hosting region |
| S3-compatible object storage configured by the user | The user uploads, lists, downloads or restores backups with S3 storage | Backup files, object keys, bucket name, request metadata and the access credentials entered by the user | The S3 endpoint, bucket and region configured by the user |
| Webhook endpoints configured by the user | A backup or restore job changes state and the user has configured a webhook | Job status and notification payload defined by PG Back Web, request metadata and any credential the user configures | The webhook URL configured by the user |

No data is sent to the publisher. PG Back Web is an independent integration
and does not include analytics or telemetry.

## 7. Data sharing

The package does not sell, rent, or share application data. Data is shared only
with services the user configures, such as target PostgreSQL servers,
S3-compatible storage, webhook endpoints or a reverse proxy.

## 8. Changes to this policy

Material changes will be published in this repository and noted in the
application release notes.

## 9. License notices and attribution

- PG Back Web is licensed under the GNU Affero General Public License v3.0
  (AGPL-3.0). Source: <https://github.com/eduardolat/pgbackweb>
- The TOS integration files in this repository are licensed under the GNU
  Affero General Public License v3.0. See `LICENSE`.
- PostgreSQL is licensed under the PostgreSQL License.
  Source: <https://www.postgresql.org/about/licence/>
- The container images include Debian Linux packages, Go runtime components
  and other third-party software under their respective licenses.
- PG Back Web and its name and logo remain subject to the upstream project's
  terms. This package is an independent integration and is not affiliated with
  or endorsed by the upstream project.
- This repository distributes only the TOS integration files (compose and
  metadata) and does not modify the upstream application.

## 10. Contact

Publisher: Lesmor

Issues and privacy questions:

<https://github.com/untank/tos-pgbackweb-docker/issues>
