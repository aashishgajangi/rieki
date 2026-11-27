#!/bin/bash
# Sets (or resets) the cloud admin login for admin.rieki.app: a password and
# an authenticator app (Google / Microsoft Authenticator). Run it yourself in
# a terminal on this PC — it asks for the new password. The login goes into
# the cloud service's env file on the server (readable by root only), then
# the service restarts. Losing the phone: run this again.
set -euo pipefail
cd "$(dirname "$0")/../cloud"
HOST=root@147.93.154.254
mkdir -p "$HOME/.cache"
TMP=$(mktemp -d -p "$HOME/.cache" rieki-admin.XXXXXX); chmod 700 "$TMP"
trap 'rm -rf "$TMP"' EXIT
dart run tool/admin_setup.dart "$TMP/admin.env" "$TMP/qr.svg"
echo
echo "A QR code opens now. On your phone: Google Authenticator → + → Scan a QR code."
xdg-open "$TMP/qr.svg" >/dev/null 2>&1 || echo "Open this file to see it: $TMP/qr.svg"
read -rp "Scanned it, and the app shows 'Rieki Cloud' with a 6-digit code? Press Enter to save the login… "
ssh "$HOST" "sed -i '/^RIEKI_ADMIN_/d' /var/www/rieki-cloud/env && cat >> /var/www/rieki-cloud/env && chmod 600 /var/www/rieki-cloud/env && systemctl restart rieki-cloud" < "$TMP/admin.env"
sleep 2
ssh "$HOST" 'systemctl is-active rieki-cloud; curl -s -o /dev/null -w "admin login page on the server: %{http_code}\n" http://127.0.0.1:47401/login'
echo "Done. Open https://admin.rieki.app and sign in with the password and the app's code."
