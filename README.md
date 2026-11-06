# Rieki (利益)

Offline-first costing, purchase, production and POS app for Indian small
businesses. Food manufacturing first; other industries via packs.

Start with `CLAUDE.md` (rules) and `docs/` (spec, costing rules, roadmap).

## Setup (Debian/Ubuntu)

```bash
# one-time: Linux desktop build tools (needs sudo)
sudo apt install cmake ninja-build pkg-config libgtk-3-dev clang

# Flutter SDK is in ~/development/flutter
echo 'export PATH="$HOME/development/flutter/bin:$PATH"' >> ~/.bashrc && source ~/.bashrc

# engine tests (golden cases)
cd packages/rieki_core && dart pub get && dart test

# run the app
cd app && flutter pub get && flutter run -d linux     # or -d chrome
```

## Android
```bash
# The global ~/.gradle/gradle.properties enables the configuration cache, which
# breaks Flutter's Android build — disable it per build (don't edit the global file):
cd app && GRADLE_OPTS="-Dorg.gradle.configuration-cache=false" flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```
Flutter uses the SDK at ~/Android/Sdk (`flutter config --android-sdk`).
Release APK is signed with the debug key — fine for testing, not for Play Store.
