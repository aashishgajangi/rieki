#!/bin/bash
# Renders every app icon from branding/*.svg (Chrome headless; no extra tools).
#   Android: legacy mipmaps, adaptive foreground + monochrome (themed icons)
#   Play Store: branding/out/play-512.png
#   Windows: app/windows/runner/resources/app_icon.ico
#   Linux: app/linux/runner/icon.png (window icon) + branding/out/rieki-256.png
set -eu
cd "$(dirname "$0")/.."
ROOT=$PWD
CHROME=${CHROME:-google-chrome}
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
mkdir -p branding/out

# render SVG SIZE OUT.png
render() {
  printf '<html><body style="margin:0;background:transparent"><img src="file://%s" width="%s" height="%s" style="display:block"></body></html>' \
    "$ROOT/$1" "$2" "$2" > "$TMP/r.html"
  "$CHROME" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor=1 \
    --default-background-color=00000000 --window-size="$2,$2" \
    --screenshot="$3" "file://$TMP/r.html" >/dev/null 2>&1
  [ -s "$3" ] || { echo "render failed: $1 $2"; exit 1; }
}

RES=app/android/app/src/main/res
for d in mdpi:48:108 hdpi:72:162 xhdpi:96:216 xxhdpi:144:324 xxxhdpi:192:432; do
  IFS=: read -r name legacy adaptive <<< "$d"
  mkdir -p "$RES/mipmap-$name"
  render branding/icon-rounded.svg "$legacy" "$RES/mipmap-$name/ic_launcher.png"
  render branding/icon-foreground.svg "$adaptive" "$RES/mipmap-$name/ic_launcher_foreground.png"
  render branding/icon-monochrome.svg "$adaptive" "$RES/mipmap-$name/ic_launcher_monochrome.png"
done
mkdir -p "$RES/mipmap-anydpi-v26"
cat > "$RES/mipmap-anydpi-v26/ic_launcher.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@color/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>
</adaptive-icon>
XML
cat > "$RES/values/ic_launcher_background.xml" <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="ic_launcher_background">#F7F1E3</color>
</resources>
XML

render branding/icon-square.svg 512 branding/out/play-512.png
render branding/icon-rounded.svg 256 branding/out/rieki-256.png
render branding/icon-rounded.svg 256 app/linux/runner/icon.png

for s in 16 24 32 48 64 128 256; do render branding/icon-rounded.svg $s "$TMP/ico-$s.png"; done
(cd app && dart run tool/make_ico.dart "$TMP" windows/runner/resources/app_icon.ico)
echo "icons done"
