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

restore_release() {
  echo "== reinstalling the normal app"
  flutter build apk --release >/dev/null 2>&1 && $D install -r build/app/outputs/flutter-apk/app-release.apk | tail -1
  $D shell am force-stop in.rieki.rieki
}
trap restore_release EXIT

echo "== backup of real data"
flutter build apk --debug >/dev/null 2>&1 && $D install -r build/app/outputs/flutter-apk/app-debug.apk | tail -1
B=~/Documents/rieki-phone-backup-$(date +%F_%H%M).sqlite
$D shell am force-stop in.rieki.rieki
$D exec-out run-as in.rieki.rieki cat files/rieki.sqlite > "$B" && echo "saved $B ($(stat -c %s "$B") bytes)"
# Recent changes may still be in the write-ahead log: keep it next to the
# backup (SQLite reads "<name>-wal" automatically when the file is opened).
if $D shell run-as in.rieki.rieki ls files/rieki.sqlite-wal >/dev/null 2>&1; then
  $D exec-out run-as in.rieki.rieki cat files/rieki.sqlite-wal > "$B-wal" && echo "saved $B-wal ($(stat -c %s "$B-wal") bytes)"
fi
if [ "$(stat -c %s "$B")" -lt 4096 ]; then echo "backup failed — stopping before the test"; exit 1; fi

# Optional: DIAG_FILES="a.jpg b.pdf" copies files into the TEST app's own
# storage (files/diag) for local diagnostic tests — never the owner's data.
if [ -n "${DIAG_FILES:-}" ]; then
  $D shell run-as in.rieki.rieki mkdir -p files/diag
  for F in $DIAG_FILES; do
    $D push "$F" /data/local/tmp/rieki_diag >/dev/null && \
      $D shell run-as in.rieki.rieki cp /data/local/tmp/rieki_diag "files/diag/$(basename "$F")" && \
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
