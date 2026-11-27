#!/bin/bash
# Publishes rieki.app: uploads website/ to /var/www/rieki on the VPS, builds
# there, checks nginx, reloads it, and verifies every page.
# Touches ONLY /var/www/rieki and /etc/nginx/sites-available/rieki.app — the
# server runs other sites and databases; never change anything else.
#   tool/deploy_website.sh                  # content update
#   tool/deploy_website.sh --install-nginx  # also (re)install the nginx file
set -euo pipefail
cd "$(dirname "$0")/../website"
HOST=root@147.93.154.254
echo "== upload"
rsync -a --delete --exclude node_modules --exclude dist --exclude .astro --exclude nginx/ --exclude downloads/ ./ "$HOST:/var/www/rieki/"
echo "== build on the server"
ssh "$HOST" 'cd /var/www/rieki && npm install --no-audit --no-fund --silent && npm run build 2>&1 | grep -E "page\(s\) built|csp.conf|rror"'
if [ "${1:-}" = "--install-nginx" ]; then
  echo "== nginx file"
  scp deploy/rieki.app.nginx.conf "$HOST:/etc/nginx/sites-available/rieki.app.new"
  ssh "$HOST" 'cd /etc/nginx/sites-available && cp rieki.app rieki.app.bak 2>/dev/null || true; mv rieki.app.new rieki.app; ln -sf /etc/nginx/sites-available/rieki.app /etc/nginx/sites-enabled/rieki.app'
fi
echo "== check + reload nginx (CSP hashes change with each build)"
ssh "$HOST" 'if nginx -t 2>/dev/null; then systemctl reload nginx; else nginx -t; [ -f /etc/nginx/sites-available/rieki.app.bak ] && mv /etc/nginx/sites-available/rieki.app.bak /etc/nginx/sites-available/rieki.app; echo "nginx test FAILED — previous rieki.app config restored, nothing reloaded"; exit 1; fi'
echo "== verify"
fail=0
for p in / /pricing /download /privacy /terms /support /delete-account /sitemap-index.xml /robots.txt /og.png; do
  c=$(curl -s -o /dev/null -w '%{http_code}' "https://rieki.app$p")
  printf '  %-20s %s\n' "$p" "$c"; [ "$c" = 200 ] || fail=1
done
c=$(curl -s -o /dev/null -w '%{http_code}' https://rieki.app/nope); printf '  %-20s %s (want 404)\n' /nope "$c"; [ "$c" = 404 ] || fail=1
exit $fail
