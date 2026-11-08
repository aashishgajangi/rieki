#!/bin/bash
# Full on-device test on the owner's phone, safely:
#   1. back up the real data to ~/Documents
#   2. run the end-to-end test with its own temp database (--no-uninstall!)
#   3. ALWAYS reinstall the normal release app (the test build hangs on the
#      Flutter logo if opened normally) — even if the test fails.
set -u
DEVICE=${1:-59211FDCH000FS}
export PATH=$HOME/development/flutter/bin:$HOME/Android/Sdk/platform-tools:$PATH
export GRADLE_OPTS="-Dorg.gradle.configuration-cache=false"
cd "$(dirname "$0")/../app"
D="adb -s $DEVICE"
APP=com.gajangi.rieki

restore_release() {
  echo "== reinstalling the normal app"
  flutter build apk --release >/dev/null 2>&1 && $D install -r build/app/outputs/flutter-apk/app-release.apk | tail -1
  $D shell am force-stop $APP
}
trap restore_release EXIT

echo "== backup of real data"
if [ "$($D get-state 2>/dev/null)" != "device" ]; then echo "phone $DEVICE not connected — stopping"; trap - EXIT; exit 1; fi
HAD_APP=$($D shell pm list packages "$APP" | grep -c "package:$APP\$")
flutter build apk --debug >/dev/null 2>&1 && $D install -r build/app/outputs/flutter-apk/app-debug.apk | tail -1
$D shell am force-stop $APP
if [ "$HAD_APP" = "0" ] || ! $D shell run-as $APP ls files/rieki.sqlite >/dev/null 2>&1; then
  echo "no Rieki data on this phone — nothing to back up"
else
  B=~/Documents/rieki-phone-backup-$(date +%F_%H%M).sqlite
  $D exec-out run-as $APP cat files/rieki.sqlite > "$B" && echo "saved $B ($(stat -c %s "$B") bytes)"
  # Recent changes may still be in the write-ahead log: keep it next to the
  # backup (SQLite reads "<name>-wal" automatically when the file is opened).
  if $D shell run-as $APP ls files/rieki.sqlite-wal >/dev/null 2>&1; then
    $D exec-out run-as $APP cat files/rieki.sqlite-wal > "$B-wal" && echo "saved $B-wal ($(stat -c %s "$B-wal") bytes)"
  fi
  if [ "$(stat -c %s "$B")" -lt 4096 ]; then echo "backup failed — stopping before the test"; rm -f "$B"; exit 1; fi
fi

# Optional: DIAG_FILES="a.jpg b.pdf" copies files into the TEST app's own
# storage (files/diag) for local diagnostic tests — never the owner's data.
if [ -n "${DIAG_FILES:-}" ]; then
  $D shell run-as $APP mkdir -p files/diag
  for F in $DIAG_FILES; do
    $D push "$F" /data/local/tmp/rieki_diag >/dev/null && \
      $D shell run-as $APP cp /data/local/tmp/rieki_diag "files/diag/$(basename "$F")" && \
      $D shell rm /data/local/tmp/rieki_diag && echo "diag file $(basename "$F")"
  done
fi

# Which on-device tests: TESTS="integration_test/x_test.dart ..." to pick.
TESTS=${TESTS:-"integration_test/full_flow_test.dart integration_test/bill_ocr_test.dart"}
for T in $TESTS; do
  echo "== $T"
  LOG=build/phone_$(basename "$T" .dart).log
  flutter test "$T" -d "$DEVICE" --no-uninstall > "$LOG" 2>&1
  grep -E "All tests|Some tests|Expected|Actual|\[E\]" "$LOG"
  echo "   (full output: app/$LOG)"
done
