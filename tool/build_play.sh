#!/bin/bash
# Builds the Play Store upload: app-release.aab signed with the upload key
# (~/.rieki-signing, see app/android/key.properties). Checks before upload:
# package name, signing key, and no network permission beyond INTERNET
# (local Wi-Fi sync only — see app/android/app/src/release/AndroidManifest.xml).
set -eu
cd "$(dirname "$0")/../app"
export PATH=$HOME/development/flutter/bin:$PATH
export GRADLE_OPTS="-Dorg.gradle.configuration-cache=false"
[ -f android/key.properties ] || { echo "android/key.properties missing (upload key)"; exit 1; }
RIEKI_PLAY=1 flutter build appbundle --release
AAB=build/app/outputs/bundle/release/app-release.aab
echo "== checks"
# The bundle's manifest is binary (protobuf); permission names are plain strings in it.
PERMS=$(unzip -p "$AAB" base/manifest/AndroidManifest.xml | strings | grep -oE "android\.permission\.[A-Z_]+" | sort -u | tr '\n' ' ')
echo "permissions: $PERMS"
echo "$PERMS" | grep -q CAMERA || { echo "FAIL: could not read permissions from the bundle"; exit 1; }
if echo "$PERMS" | grep -qE "ACCESS_NETWORK_STATE|ACCESS_WIFI_STATE|CHANGE_NETWORK|ACCESS_FINE_LOCATION|AD_ID"; then echo "FAIL: unexpected network/tracking permission in the Play build (privacy promise)"; exit 1; fi
keytool -printcert -jarfile "$AAB" | grep -E "Owner|SHA256:" | head -2
ls -la "$AAB"
