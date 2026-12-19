#!/bin/bash
# Build and validate the TOS 7 Docker application package for pgbackweb.
#
# The submission archive must contain exactly four files at its root:
#   config.ini, pgbackweb.lang, pgbackweb.svg, docker-compose.yml
set -euo pipefail
cd "$(dirname "$0")"

APPID="pgbackweb"
PLATFORM_ARG="${1:-x86_64}"
case "$PLATFORM_ARG" in
    x86_64|aarch64) PLATFORM="$PLATFORM_ARG" ;;
    *) echo "ERROR: unsupported platform: $PLATFORM_ARG" >&2; exit 2 ;;
esac
ROOT="$(pwd)"
DIST="$ROOT/dist"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
FILES=(config.ini "${APPID}.lang" "${APPID}.svg" docker-compose.yml)
for f in "${FILES[@]}"; do
    [ -f "$f" ] || { echo "ERROR: missing required file: $f" >&2; exit 1; }
done
cp "${FILES[@]}" "$STAGE"/
python3 - "$STAGE/config.ini" "$PLATFORM" <<'PYCFG'
import json, sys
p, plat = sys.argv[1], sys.argv[2]
with open(p, encoding='utf-8') as fh:
    cfg = json.load(fh)
cfg['platform'] = plat
with open(p, 'w', encoding='utf-8') as fh:
    json.dump(cfg, fh, ensure_ascii=False, indent=2)
    fh.write('\n')
PYCFG
cd "$STAGE"
export TARGET_PLATFORM="$PLATFORM"
OUT="$DIST/${APPID}_${PLATFORM}.tar.gz"

die() {
    echo "ERROR: $*" >&2
    exit 1
}

# --- config.ini: strict JSON and Docker fields ---
python3 - "$APPID" <<'PY'
import json
import sys
import os
import re

appid = sys.argv[1]
with open("config.ini", encoding="utf-8") as fh:
    cfg = json.load(fh)

required = ["id", "icon", "publisher", "exec", "version", "help",
            "category", "platform", "application_type", "user",
            "compose_project", "depend"]
for key in required:
    if key not in cfg or cfg[key] in ("", None, [], {}):
        raise SystemExit(f"config.ini: required field {key!r} is missing/empty")

if cfg["id"] != appid:
    raise SystemExit(f"config.ini: id must be {appid!r}")
if cfg["application_type"] != "docker":
    raise SystemExit("config.ini: application_type must be 'docker'")
if cfg["platform"] != os.environ.get("TARGET_PLATFORM"):
    raise SystemExit(f"config.ini: platform must be {os.environ.get('TARGET_PLATFORM')!r}")
if cfg["icon"] != f"/images/icons/{appid}.svg":
    raise SystemExit("config.ini: icon path must be /images/icons/<appid>.svg")
if "DockerEngine" not in cfg.get("depend", []):
    raise SystemExit("config.ini: depend must include DockerEngine")
if cfg.get("open_path") is not True:
    raise SystemExit("config.ini: open_path must be true")
if cfg.get("path") != "http://${ip}:8085":
    raise SystemExit("config.ini: path must be http://${ip}:8085")
if cfg.get("compose_project") != appid:
    raise SystemExit("config.ini: compose_project must equal id")
if cfg.get("user") != appid:
    raise SystemExit("config.ini: user must equal id for this PoC")
if not re.fullmatch(r"\d+(\.\d+){0,3}(-[0-9A-Za-z.]+)?", str(cfg.get("version", ""))):
    raise SystemExit("config.ini: bad version format")
if not os.path.isfile(f"{appid}.svg"):
    raise SystemExit(f"missing icon: {appid}.svg")
print("config.ini OK")
PY

# --- app.lang: 26 sections, non-empty name/auth/descript, LF/UTF-8 ---
python3 - "$APPID" <<'PY'
import configparser
import sys

appid = sys.argv[1]
raw = open(f"{appid}.lang", "rb").read()
if raw.startswith(b"\xef\xbb\xbf"):
    raise SystemExit("app.lang: UTF-8 BOM is not allowed")
if b"\r\n" in raw:
    raise SystemExit("app.lang: CRLF is not allowed")
if b";" in raw:
    raise SystemExit("app.lang: semicolon (;) is not allowed")

cp = configparser.ConfigParser(interpolation=None, strict=False)
cp.read_string(raw.decode("utf-8"))
sections = cp.sections()
expected = [
    "zh-cn", "zh-hk", "en-us", "ko-kr", "ja-jp", "de-de", "fr-fr",
    "it-it", "es-es", "hu-hu", "pl-pl", "tr-tr", "ru-ru", "pt-pt",
    "cs-cz", "da-dk", "nl-nl", "nb-no", "sv-se", "el-gr", "ro-ro",
    "th-th", "vi-vn", "id-id", "ar-sa", "he-il",
]
missing = [s for s in expected if s not in sections]
if missing:
    raise SystemExit(f"app.lang: missing sections: {missing}")
for section in sections:
    for key in ("name", "auth", "descript"):
        value = (cp.get(section, key, fallback="") or "").strip().strip('"').strip()
        if not value:
            raise SystemExit(f"app.lang: [{section}] {key} is empty")
print(f"app.lang OK ({len(sections)} sections)")
PY

# --- icon: SVG, size, TOS icon rules ---
python3 - "$APPID" <<'PY'
import os
import re
import sys
import xml.etree.ElementTree as ET

appid = sys.argv[1]
path = f"{appid}.svg"
raw = open(path, "rb").read()
if len(raw) > 50 * 1024:
    raise SystemExit("icon exceeds 50 KB")
if b"<!DOCTYPE" in raw.upper() or b"<!ENTITY" in raw.upper():
    raise SystemExit("icon must not contain DOCTYPE/ENTITY")
root = ET.fromstring(raw)
start_tags = 0
for elem in root.iter():
    start_tags += 1
    if isinstance(elem.tag, str):
        local = elem.tag.rsplit("}", 1)[-1].lower()
        if local in {"script", "foreignobject", "iframe", "object", "embed"}:
            raise SystemExit(f"icon contains forbidden tag: {local}")
    for key, value in elem.attrib.items():
        local_key = key.rsplit("}", 1)[-1].lower()
        if local_key.startswith("on"):
            raise SystemExit(f"icon contains event attribute: {key}")
        if local_key == "href" and value.strip():
            scheme = value.strip().lower().split(":", 1)[0]
            if scheme in {"javascript", "vbscript", "file", "ftp", "about", "blob"}:
                raise SystemExit(f"icon contains forbidden href: {value}")
if start_tags > 50:
    raise SystemExit(f"icon has too many start tags: {start_tags}")
print(f"icon OK ({len(raw)} bytes, {start_tags} elements)")
PY

# --- docker-compose.yml: basic TOS Docker rules ---
python3 <<'PY'
import re
import sys

text = open("docker-compose.yml", encoding="utf-8").read()
if "\r\n" in text:
    raise SystemExit("docker-compose.yml: CRLF is not allowed")
for needle, message in [
    ("privileged: true", "privileged mode is prohibited"),
    ("network_mode: host", "host network is prohibited"),
    ("build:", "images must be prebuilt from Docker Hub"),
]:
    if needle in text:
        raise SystemExit(f"docker-compose.yml: {message}")
if ":latest" in text:
    raise SystemExit("docker-compose.yml: :latest tag is prohibited")
if re.search(r"(?<!\$)\$(?!\$)(?!\{)", text):
    raise SystemExit(
        "docker-compose.yml: unescaped '$' found; Compose interpolates it. "
        "Use '$$' for shell variables inside command/healthcheck strings "
        "(intentional Compose interpolation must use '${...}')."
    )
if text.count("healthcheck:") < 2:
    raise SystemExit("docker-compose.yml: every service needs a healthcheck")
if text.count('user: "') < 2:
    raise SystemExit("docker-compose.yml: every service needs a non-root user")
if "x-app-meta:" not in text:
    raise SystemExit("docker-compose.yml: x-app-meta is required for a WebUI app")
if "condition: service_healthy" not in text:
    raise SystemExit("docker-compose.yml: depends_on healthy condition is required")
if "condition: service_completed_successfully" not in text:
    raise SystemExit("docker-compose.yml: init completion condition is required")
if re.search(r"^\s*-?\s*/Volume\*", text, re.M):
    raise SystemExit("docker-compose.yml: /Volume* is not allowed")
print("docker-compose.yml basic checks OK")
PY

python3 <<'PY'
import sys

try:
    import yaml
except ImportError:
    print("WARN: PyYAML unavailable; skipped YAML structural validation", file=sys.stderr)
    raise SystemExit(0)

with open("docker-compose.yml", encoding="utf-8") as fh:
    doc = yaml.safe_load(fh)

services = doc.get("services")
expected_services = {"pgbackweb", "pgbackweb-db", "pgbackweb-init"}
if not isinstance(services, dict) or set(services) != expected_services:
    raise SystemExit("compose: expected services pgbackweb, pgbackweb-db and pgbackweb-init")

for name, svc in services.items():
    if not svc.get("image"):
        raise SystemExit(f"compose: {name} has no image")
    if not svc.get("user"):
        raise SystemExit(f"compose: {name} has no user")
    if name != "pgbackweb-init":
        if "healthcheck" not in svc:
            raise SystemExit(f"compose: {name} has no healthcheck")
        if svc.get("restart") != "unless-stopped":
            raise SystemExit(f"compose: {name} restart must be unless-stopped")
    if svc.get("privileged"):
        raise SystemExit(f"compose: {name} uses privileged")
    if svc.get("network_mode") == "host":
        raise SystemExit(f"compose: {name} uses host network")
    if "build" in svc:
        raise SystemExit(f"compose: {name} must use a prebuilt Docker Hub image")
    image = str(svc.get("image", ""))
    if image.endswith(":latest") or ":" not in image:
        raise SystemExit(f"compose: {name} must use a fixed image tag")

init = services["pgbackweb-init"]
if init.get("container_name") != "pgbackweb-init":
    raise SystemExit("compose: pgbackweb-init container_name must be pgbackweb-init")
if init.get("user") != "1000:1000":
    raise SystemExit("compose: pgbackweb-init user must be 1000:1000 (non-root)")
if init.get("restart") != "no":
    raise SystemExit("compose: pgbackweb-init restart must be 'no'")
if init.get("image") != "postgres:18":
    raise SystemExit("compose: pgbackweb-init image must be postgres:18")
if "healthcheck" in init:
    raise SystemExit("compose: pgbackweb-init must not have a healthcheck")
init_vols = init.get("volumes") or []
for required_vol in (
    "/Volume1/DockerAppData/pgbackweb/data:/data",
    "/Volume1/DockerAppData/pgbackweb/backups:/backups",
    "/Volume1/DockerAppData/pgbackweb/pgdata:/pgdata",
):
    if required_vol not in init_vols:
        raise SystemExit(f"compose: pgbackweb-init missing volume {required_vol}")
if "ALL" not in (init.get("cap_drop") or []):
    raise SystemExit("compose: pgbackweb-init must drop all capabilities")
if init.get("cap_add"):
    raise SystemExit("compose: pgbackweb-init must not add capabilities")
init_cmd = " ".join(str(c) for c in (init.get("command") or []))
for needle in ("/data/pg_password", "/data", "/backups", "/pgdata"):
    if needle not in init_cmd:
        raise SystemExit(f"compose: pgbackweb-init command is missing {needle}")

app = services["pgbackweb"]
if app.get("container_name") != "pgbackweb":
    raise SystemExit("compose: pgbackweb container_name must equal the app id")
if "8085:8085" not in (app.get("ports") or []):
    raise SystemExit("compose: pgbackweb must publish 8085:8085")
if app.get("user") != "1000:1000":
    raise SystemExit("compose: pgbackweb user must be 1000:1000")
if app.get("image") != "eduardolat/pgbackweb:0.6.2":
    raise SystemExit("compose: pgbackweb image must be eduardolat/pgbackweb:0.6.2")
for required_vol in (
    "/Volume1/DockerAppData/pgbackweb/data:/data",
    "/Volume1/DockerAppData/pgbackweb/backups:/backups",
):
    if required_vol not in (app.get("volumes") or []):
        raise SystemExit(f"compose: pgbackweb missing volume {required_vol}")
app_env = app.get("environment") or []
if any(str(item).startswith("PBW_POSTGRES_CONN_STRING=") for item in app_env):
    raise SystemExit("compose: pgbackweb connection string must be built at runtime, not hard-coded")
app_command = " ".join(str(c) for c in (app.get("command") or []))
for needle in ("PBW_POSTGRES_CONN_STRING", "/data/pg_password", "/data/encryption_key", "docker-entrypoint.sh"):
    if needle not in app_command:
        raise SystemExit(f"compose: pgbackweb command is missing {needle}")
app_deps = app.get("depends_on") or {}
db_dep = app_deps.get("pgbackweb-db") or {}
if db_dep.get("condition") != "service_healthy":
    raise SystemExit("compose: pgbackweb must depend on a healthy pgbackweb-db")
init_dep = app_deps.get("pgbackweb-init") or {}
if init_dep.get("condition") != "service_completed_successfully":
    raise SystemExit("compose: pgbackweb must depend on pgbackweb-init completion")

db = services["pgbackweb-db"]
if db.get("user") != "1000:1000":
    raise SystemExit("compose: pgbackweb-db user must be 1000:1000")
db_init_dep = (db.get("depends_on") or {}).get("pgbackweb-init") or {}
if db_init_dep.get("condition") != "service_completed_successfully":
    raise SystemExit("compose: pgbackweb-db must depend on pgbackweb-init completion")
if "/Volume1/DockerAppData/pgbackweb/pgdata:/var/lib/postgresql" not in (db.get("volumes") or []):
    raise SystemExit("compose: pgbackweb-db must bind absolute pgdata:/var/lib/postgresql")
if "/Volume1/DockerAppData/pgbackweb/data:/data:ro" not in (db.get("volumes") or []):
    raise SystemExit("compose: pgbackweb-db must mount data read-only for the password file")
for required_env in (
    "POSTGRES_USER=pgbackweb",
    "POSTGRES_DB=pgbackweb",
    "POSTGRES_PASSWORD_FILE=/data/pg_password",
):
    if required_env not in (db.get("environment") or []):
        raise SystemExit(f"compose: pgbackweb-db missing environment {required_env}")
if any(str(item).startswith("POSTGRES_HOST_AUTH_METHOD=") for item in (db.get("environment") or [])):
    raise SystemExit("compose: pgbackweb-db must not use trust authentication")
if any(str(item).startswith("POSTGRES_PASSWORD=") for item in (db.get("environment") or [])):
    raise SystemExit("compose: pgbackweb-db password must come from a generated file")

meta = (doc.get("x-app-meta") or {}).get("web") or {}
if meta.get("port") != 8085 or meta.get("protocol") != "http":
    raise SystemExit("compose: x-app-meta.web must be 8085/http")

print("compose YAML structure OK")
PY

if command -v docker >/dev/null 2>&1 && docker compose version >/dev/null 2>&1; then
    docker compose -f docker-compose.yml config -q
    echo "docker compose config OK"
else
    echo "WARN: docker compose CLI unavailable; skipped compose config validation" >&2
fi

# --- text hygiene: LF and no BOM for the four package files ---
python3 - "${FILES[@]}" <<'PY'
import sys
for path in sys.argv[1:]:
    raw = open(path, "rb").read()
    if raw.startswith(b"\xef\xbb\xbf"):
        raise SystemExit(f"{path}: UTF-8 BOM is not allowed")
    if b"\r\n" in raw:
        raise SystemExit(f"{path}: CRLF is not allowed")
print("text hygiene OK")
PY

# --- package exactly the four files ---
mkdir -p "$DIST"
mkdir -p "$DIST"
tar -czf "$OUT" "${FILES[@]}"
mapfile -t entries < <(tar -tzf "$OUT" | sed 's|^\./||')
if [ "${#entries[@]}" -ne 4 ]; then
    echo "ERROR: archive must contain exactly 4 files, found ${#entries[@]}" >&2
    printf '  %s\n' "${entries[@]}" >&2
    exit 1
fi
for f in "${FILES[@]}"; do
    printf '%s\n' "${entries[@]}" | grep -qx "$f" || die "archive missing $f"
done

echo ">>> Package: $OUT"
sha256sum "$OUT"
tar -tzf "$OUT"
