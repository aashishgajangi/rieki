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
$D exec-out run-as in.rieki.rieki cat files/rieki.sqlite > "$B" && echo "saved $B ($(stat -c %s "$B") bytes)"

echo "== end-to-end test"
flutter test integration_test/full_flow_test.dart -d "$DEVICE" --no-uninstall 2>&1 | grep -E "All tests|Some tests|Expected|Actual"
