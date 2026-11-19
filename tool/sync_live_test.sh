#!/usr/bin/env bash
# Real Wi-Fi sync test: this PC is the main device, the phone joins, bills,
# syncs, takes over as main, and receives a bill from the PC.
# Both use temporary books — neither device's Rieki data is touched.
# Usage: tool/sync_live_test.sh [phone-serial]   (PC and phone on the same Wi-Fi)
set -euo pipefail
cd "$(dirname "$0")/../app"
SERIAL="${1:-36171JEGR12110}"
adb -s "$SERIAL" get-state >/dev/null || { echo "phone $SERIAL not connected"; exit 1; }
# Never over a Play Store copy: flutter would uninstall it (and its data).
if adb -s "$SERIAL" shell pm list packages -i com.gajangi.rieki | grep -q 'installer=com.android.vending'; then
  echo "Rieki on $SERIAL is the Play Store version — stopping, nothing installed or removed."; exit 1
fi
OFFER_FILE="$(mktemp)"; rm -f "$OFFER_FILE"
LOG=build/sync_live_pc.log
OFFER_FILE="$OFFER_FILE" flutter test test/live/sync_live_pc_test.dart --tags live --run-skipped >"$LOG" 2>&1 &
PC=$!
for _ in $(seq 120); do [ -s "$OFFER_FILE" ] && break; sleep 1; done
[ -s "$OFFER_FILE" ] || { echo "PC side did not start"; cat "$LOG"; kill $PC; exit 1; }
echo "== PC serving; running the phone side"
GRADLE_OPTS="-Dorg.gradle.configuration-cache=false" flutter test integration_test/sync_live_test.dart \
  -d "$SERIAL" --no-uninstall --dart-define=OFFER="$(cat "$OFFER_FILE")" 2>&1 | tail -5
wait $PC && echo "== PC side passed" || { echo "== PC side FAILED"; }
grep -E "PC:|passed|FAIL|Expected|Actual" "$LOG" | tail -15
rm -f "$OFFER_FILE"
echo "== reinstalling the normal app on the phone"
GRADLE_OPTS="-Dorg.gradle.configuration-cache=false" flutter build apk --release >/dev/null 2>&1
adb -s "$SERIAL" install -r build/app/outputs/flutter-apk/app-release.apk | tail -1
