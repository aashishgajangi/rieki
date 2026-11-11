#!/usr/bin/env bash
# Uploads the Linux packages from tool/build_linux.sh to
# https://rieki.app/downloads/ (only /var/www/rieki/downloads on the VPS).
# Keeps the previous version's files; SHA256SUMS and MD5SUMS list the current ones.
set -euo pipefail
cd "$(dirname "$0")/../app/build/dist"
HOST=root@147.93.154.254
sha256sum -c SHA256SUMS
md5sum -c MD5SUMS
ssh "$HOST" 'mkdir -p /var/www/rieki/downloads'
rsync -a --chmod=F644 ./*.deb ./*.tar.gz SHA256SUMS MD5SUMS "$HOST:/var/www/rieki/downloads/"
for f in *.deb *.tar.gz SHA256SUMS MD5SUMS; do
  printf '  %-40s %s\n' "$f" "$(curl -s -o /dev/null -w '%{http_code} %{content_type}' "https://rieki.app/downloads/$f")"
done
