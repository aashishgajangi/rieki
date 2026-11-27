# Rieki — rules for every AI coding session

Rieki is an offline-first costing, purchase, production and POS app for Indian
small businesses (food manufacturing first, then other industries via packs).
The owner reviews behaviour and numbers, not code — so tests are the contract.

Read `docs/` before changing anything non-trivial:
- `docs/00-master-plan.md` — direction, architecture, decisions and the live roadmap (start here)
- `docs/01-product-spec.md` — what we build and for whom
- `docs/02-core-model.md` — the industry-neutral building blocks
- `docs/03-costing-rules.md` — exact maths and rounding (source of truth)
- `docs/04-industry-packs.md` — how industries are configured
- `docs/05-roadmap.md` — history of finished milestones
- `docs/08-foundation.md` — permanent ids and entry confirmation (1.4)
- `docs/09-team.md` — staff logins, rights, who did what (1.5)
- `docs/10-cloud.md` — cloud sync: mailbox, E2E encryption, Firebase login, scaling (2.0)

## Non-negotiable rules

1. **No floating point for money or quantity. Ever.** Use `Rational`
   (`package:rational`, via helpers in `rieki_core/lib/src/num.dart`). `double` must not appear in `packages/rieki_core`
   except in UI formatting code outside the core.
2. **All maths lives in `packages/rieki_core`** (pure Dart, no Flutter imports).
   The app only calls it. Never re-implement a calculation in UI code.
3. **Rounding happens only where `docs/03-costing-rules.md` says it does.**
   Intermediate values stay exact (Rational) or at 6-decimal scale.
4. **The stock ledger is append-only.** Stock is derived from movements.
   Corrections are reversal movements, never edits or deletes.
5. **No industry-specific code in the core.** No `if (industry == ...)`.
   If an industry needs something, add a general capability and switch it on
   from an industry pack (`docs/04-industry-packs.md`).
6. **Golden cases are owned by the business owner.** Files in
   `packages/rieki_core/test/golden/` hold hand-verified expected numbers.
   Never change an expected value to make a test pass. If you think a golden
   value is wrong, stop and ask.
7. Every change to the core needs tests. Run `dart test` in
   `packages/rieki_core` before declaring work done, and report failures honestly.
8. **Privacy is the product.** No ads, analytics, tracking, accounts or
   automatic network calls. The only networking is Wi-Fi sync between the
   business's own devices (docs/07-sync-design.md): local addresses only,
   enforced in `app/lib/sync/lan.dart` (no DNS, no proxy, no public IPs),
   every message encrypted. The Android release build declares INTERNET for
   that alone (`android/app/src/release/AndroidManifest.xml`); ML Kit's
   telemetry backend is removed. The one exception, decided by the owner
   2026-11-27 (docs/10-cloud.md): the **optional cloud**, off by default —
   only for a business that turns it on, only to `cloud.rieki.app` over
   HTTPS, everything sealed on the device with a key the server never gets
   (`app/lib/sync/cloud.dart`). Never add a dependency or feature that sends
   data off the local network without the owner's explicit decision
   (docs/06-strategy.md).
9. Indian conventions: ₹, paise, lakh/crore grouping in display, GST
   (CGST+SGST intra-state, IGST inter-state), HSN codes.

## Layout

```
packages/rieki_core/   pure Dart engine (money, units, ledger, costing, pricing, GST)
app/                    Flutter app (Linux, Windows, Android; iOS/web later)
docs/                   specs — update them when behaviour changes
```

## Commands

```
cd packages/rieki_core && dart pub get && dart test
cd app && flutter pub get && flutter run -d linux
cd app && dart run build_runner build          # after changing lib/data/db.dart
cd app && flutter test --tags screenshots --run-skipped --update-goldens   # PNGs in test/screens/
```

## Testing notes
- Widget tests with Drift: create the database in the test zone, start DB
  writes without awaiting, and flush with `tester.runAsync(Future.delayed)` +
  `pump()`. Do not `await` DB work inside `runAsync` on a test-zone database,
  and do not `close()` it (both hang). Tear down with `pumpWidget(SizedBox())`,
  `store.dispose()`, `pump(Duration.zero)`.

## Android
```bash
# The global ~/.gradle/gradle.properties enables the configuration cache, which
# breaks Flutter's Android build — disable it per build (don't edit the global file):
cd app && GRADLE_OPTS="-Dorg.gradle.configuration-cache=false" flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
Flutter uses the SDK at ~/Android/Sdk (`flutter config --android-sdk`).
Release APK is signed with the debug key — for phones/testing; Play uses tool/build_play.sh.

## Play Store bundle
Version bump: `version:` in app/pubspec.yaml **and** `app/lib/version.dart`
(shown in Settings → About; test/version_test.dart fails if they differ).
`tool/build_play.sh` builds `app-release.aab` signed with the **upload key**
(`~/.rieki-signing/rieki-upload.jks`, password in the git-ignored
`app/android/key.properties`) and fails if a network permission sneaks in.
Only that script signs with the upload key (`RIEKI_PLAY=1`); every other
build, including APKs for the phones, stays debug-signed, so the installed
app keeps updating without data loss. Never commit the key or its password.

## Website (rieki.app)
`website/` is a static Astro site (like gajangi.com). Publish with
`tool/deploy_website.sh` (uploads to the VPS, builds in /var/www/rieki, nginx
check + reload, checks every page). The VPS (root@147.93.154.254) runs the
owner's other sites, apps and databases: touch ONLY /var/www/rieki,
/etc/nginx/sites-available/rieki.app and /etc/ssl/rieki — and for the cloud
(owner OK 2026-11-27, docs/10-cloud.md): /var/www/rieki-cloud,
/etc/nginx/sites-available/cloud.rieki.app (+ its enabled link; it also
serves admin.rieki.app, the cloud admin), the
database + user `rieki_cloud` in PostgreSQL. Never read or change the other
sites' files or databases. TLS: Cloudflare in
front, self-signed origin cert (Cloudflare mode "Full"). No JS on the site
(CSP blocks scripts) — keep it that way (privacy promise).

## Cloud admin
https://admin.rieki.app — password + authenticator code; set or reset with
`tool/cloud_admin_setup.sh` (the owner runs it in a terminal). Shows counts
and routing only (docs/10 "Admin").

## Play release (API)
`python3 -I tool/play_release.py --check | --validate | --commit` — bundle,
release notes, listing texts, screenshots and feature graphic from
branding/play/, through the shared helper `~/Google Play/tools/playapi.py`
(guide `PLAY-API-GUIDE.md`; key in ~/AndroidKeys, never printed or copied).
`--commit` only after the owner's "yes, push it" for that release.

## Linux release
`tool/build_linux.sh` → app/build/dist (.deb, .tar.gz, SHA256SUMS; needs glibc 2.34+);
`tool/publish_linux.sh` uploads to /var/www/rieki/downloads (https://rieki.app/downloads/),
then bump `LINUX_VERSION` in website/src/consts.ts and deploy the site.
`third_party/pdfrx_engine` is a patched copy (Linux release compiler crash) —
see its RIEKI_PATCH.md before upgrading pdfrx or Flutter.

## Where we are (update at the end of every session)
**Start of a new session: read "Status now" at the top of
`docs/00-master-plan.md`** — latest release, what is done, the pending list
in order, open owner decisions (cloud) and the next suggested step.

## Code on GitHub; Windows build
Private repo `git@github.com:aashishgajangi/rieki.git`, branch `master`.
The Linux PC is the main workstation: signing keys, Play access and the VPS
login live only there, so Play releases, licence signing and website /
downloads publishing happen only on Linux. Never commit keys.

Windows builds happen on the owner's Windows PC (Flutter can't build Windows
apps on Linux). Needs Git, Visual Studio 2022 "Desktop development with C++",
Flutter 3.47.9 (same as Linux), Windows Developer Mode. Build:
`cd app; flutter pub get; flutter test; flutter build windows --release` →
zip the WHOLE `app\build\windows\x64\runner\Release\` folder. Windows-only
fixes go to branch `windows-build`; merge on Linux before a release.
Desktop (Windows and Linux) has no photo / scanned-PDF bill reading (ML Kit
is Android only — owner decided 2026-11-26 to keep it that way for now; the
app already tells desktop users to use the phone) and no camera barcode scan.

## On-device tests (owner's phone)
Use the script — it backs up, tests, and ALWAYS reinstalls the release app:
`tool/phone_test.sh [serial]` — default is the **Pixel 6a 36171JEGR12110, the
dev/test phone** (helper of the desktop main). The owner's Pixel 10 Pro
59211FDCH000FS is his own phone: install only when he asks, back up first, no tests.
The scripts refuse a phone with the Play Store copy (flutter would uninstall it). (The test build left on the phone hangs on the Flutter logo
if the owner opens it). Manual equivalent:
```bash
cd app && GRADLE_OPTS="-Dorg.gradle.configuration-cache=false" \
  flutter test integration_test/full_flow_test.dart -d 59211FDCH000FS --no-uninstall
```
**Never omit `--no-uninstall`** — the default uninstalls the app and deletes the
owner's real data. Back up first: install the debug APK, then
`adb exec-out run-as com.gajangi.rieki cat files/rieki.sqlite > backup.sqlite`.
Afterwards reinstall the release APK.
