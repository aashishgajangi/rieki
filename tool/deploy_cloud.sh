#!/bin/bash
# Deploys the Rieki cloud (docs/10-cloud.md) to the shared VPS. Touches ONLY:
# /var/www/rieki-cloud, /etc/nginx/sites-available/cloud.rieki.app (+ link),
# /etc/ssl/rieki/cloud.*, /etc/systemd/system/rieki-cloud.service and the
# PostgreSQL database + user rieki_cloud. The database password is made on
# the server and never leaves it.
set -euo pipefail
cd "$(dirname "$0")/../cloud"
HOST=root@147.93.154.254
echo "== test + build"
dart test >/dev/null
mkdir -p build && dart compile exe bin/server.dart -o build/rieki-cloud >/dev/null
echo "== upload"
ssh "$HOST" 'mkdir -p /var/www/rieki-cloud/bin /var/www/rieki-cloud/data && chown www-data:www-data /var/www/rieki-cloud/data && chmod 750 /var/www/rieki-cloud/data'
scp -q build/rieki-cloud "$HOST:/var/www/rieki-cloud/bin/rieki-cloud.new"
scp -q deploy/rieki-cloud.service "$HOST:/etc/systemd/system/rieki-cloud.service"
scp -q deploy/cloud.rieki.app.nginx "$HOST:/etc/nginx/sites-available/cloud.rieki.app.new"
echo "== first-time setup (database, certificate) — skipped when done"
ssh "$HOST" 'bash -s' <<'REMOTE'
set -euo pipefail
cd /var/www/rieki-cloud
if [ ! -f env ]; then
  PW=$(head -c 24 /dev/urandom | base64 | tr -d "/+=" | head -c 32)
  sudo -u postgres psql -qtc "SELECT 1 FROM pg_roles WHERE rolname='rieki_cloud'" | grep -q 1 || sudo -u postgres psql -qc "CREATE ROLE rieki_cloud LOGIN PASSWORD '$PW'"
  sudo -u postgres psql -qc "ALTER ROLE rieki_cloud PASSWORD '$PW'"
  sudo -u postgres psql -qtc "SELECT 1 FROM pg_database WHERE datname='rieki_cloud'" | grep -q 1 || sudo -u postgres psql -qc "CREATE DATABASE rieki_cloud OWNER rieki_cloud"
  umask 077
  printf 'RIEKI_CLOUD_PORT=47400\nRIEKI_DB_HOST=127.0.0.1\nRIEKI_DB_NAME=rieki_cloud\nRIEKI_DB_USER=rieki_cloud\nRIEKI_DB_PASSWORD=%s\n' "$PW" > env
  echo "  database + env made"
fi
grep -q '^RIEKI_FIREBASE_PROJECT=' env || printf 'RIEKI_FIREBASE_PROJECT=kazesend-1ebd9\nRIEKI_DATA_DIR=/var/www/rieki-cloud/data\n' >> env
if [ ! -f /etc/ssl/rieki/cloud.pem ]; then
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/C=IN/O=Gajangi Technologies/CN=cloud.rieki.app" \
    -addext "subjectAltName=DNS:cloud.rieki.app" -keyout /etc/ssl/rieki/cloud.key -out /etc/ssl/rieki/cloud.pem 2>/dev/null
  chmod 600 /etc/ssl/rieki/cloud.key
  echo "  certificate made"
fi
if [ ! -f /etc/ssl/rieki/admin.pem ]; then
  openssl req -x509 -newkey rsa:2048 -nodes -days 3650 -subj "/C=IN/O=Gajangi Technologies/CN=admin.rieki.app" \
    -addext "subjectAltName=DNS:admin.rieki.app" -keyout /etc/ssl/rieki/admin.key -out /etc/ssl/rieki/admin.pem 2>/dev/null
  chmod 600 /etc/ssl/rieki/admin.key
  echo "  admin certificate made"
fi
mv bin/rieki-cloud.new bin/rieki-cloud && chmod 755 bin/rieki-cloud
cd /etc/nginx/sites-available
[ -f cloud.rieki.app ] && cp cloud.rieki.app cloud.rieki.app.bak
mv cloud.rieki.app.new cloud.rieki.app
ln -sf /etc/nginx/sites-available/cloud.rieki.app /etc/nginx/sites-enabled/cloud.rieki.app
if nginx -t 2>/dev/null; then
  systemctl daemon-reload
  systemctl enable -q rieki-cloud
  systemctl restart rieki-cloud
  systemctl reload nginx
else
  nginx -t || true
  if [ -f cloud.rieki.app.bak ]; then mv cloud.rieki.app.bak cloud.rieki.app; else rm -f cloud.rieki.app /etc/nginx/sites-enabled/cloud.rieki.app; fi
  echo "nginx test FAILED — cloud site config rolled back, nothing reloaded"; exit 1
fi
REMOTE
echo "== verify"
sleep 2
ssh "$HOST" 'systemctl is-active rieki-cloud; curl -s http://127.0.0.1:47400/health; echo'
curl -s https://cloud.rieki.app/health; echo
