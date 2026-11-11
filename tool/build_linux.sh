#!/usr/bin/env bash
# Linux packages of Rieki: a .deb (Ubuntu 22.04+/Debian 12+/Mint 21+) and a
# .tar.gz (most other distributions), plus SHA256SUMS.
# Output: app/build/dist/. Needs glibc 2.34+ on the user's machine.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/app"
VER=$(grep -m1 '^version:' pubspec.yaml | sed 's/version: //; s/+.*//')
~/development/flutter/bin/flutter build linux --release >/dev/null
BUNDLE=build/linux/x64/release/bundle
DIST=build/dist; rm -rf "$DIST"; mkdir -p "$DIST"
ID=com.gajangi.rieki

DESKTOP="[Desktop Entry]
Type=Application
Name=Rieki
GenericName=Costing & GST billing
Comment=Recipe costing, purchases, stock and GST billing — offline
Exec=rieki
Icon=$ID
Terminal=false
Categories=Office;Finance;
Keywords=costing;billing;GST;invoice;stock;recipe;
StartupWMClass=$ID"

# ---------- .deb ----------
PKG=$(mktemp -d)/rieki_${VER}_amd64
mkdir -p "$PKG/DEBIAN" "$PKG/opt/rieki" "$PKG/usr/bin" "$PKG/usr/share/applications" \
  "$PKG/usr/share/icons/hicolor/256x256/apps" "$PKG/usr/share/icons/hicolor/scalable/apps"
cp -r "$BUNDLE"/. "$PKG/opt/rieki/"
ln -s /opt/rieki/rieki "$PKG/usr/bin/rieki"
echo "$DESKTOP" > "$PKG/usr/share/applications/$ID.desktop"
cp "$ROOT/branding/out/rieki-256.png" "$PKG/usr/share/icons/hicolor/256x256/apps/$ID.png"
cp "$ROOT/branding/icon-rounded.svg" "$PKG/usr/share/icons/hicolor/scalable/apps/$ID.svg"
SIZE=$(du -sk "$PKG" | cut -f1)
cat > "$PKG/DEBIAN/control" <<CTRL
Package: rieki
Version: $VER
Architecture: amd64
Maintainer: Gajangi Technologies <support@rieki.app>
Installed-Size: $SIZE
Depends: libc6 (>= 2.34), libgtk-3-0 | libgtk-3-0t64
Section: misc
Priority: optional
Homepage: https://rieki.app
Description: Recipe costing, purchases, stock and GST billing — offline
 Rieki works out what every product really costs and does GST billing for
 small food businesses and traders in India. Works offline; talks only to
 your own devices on your Wi-Fi. No account, no ads, no tracking.
CTRL
cat > "$PKG/DEBIAN/postinst" <<'POST'
#!/bin/sh
set -e
command -v update-desktop-database >/dev/null && update-desktop-database -q /usr/share/applications || true
command -v gtk-update-icon-cache >/dev/null && gtk-update-icon-cache -q /usr/share/icons/hicolor || true
POST
chmod 755 "$PKG/DEBIAN/postinst"
fakeroot dpkg-deb --build --root-owner-group "$PKG" "$DIST/rieki_${VER}_amd64.deb" >/dev/null

# ---------- .tar.gz ----------
TAR=$(mktemp -d)/rieki
mkdir -p "$TAR"
cp -r "$BUNDLE"/. "$TAR/"
cp "$ROOT/branding/out/rieki-256.png" "$TAR/rieki.png"
echo "$DESKTOP" | sed "s|^Exec=rieki|Exec=RIEKI_DIR/rieki|; s|^Icon=$ID|Icon=RIEKI_DIR/rieki.png|" > "$TAR/rieki.desktop.in"
cat > "$TAR/install-menu-entry.sh" <<'INST'
#!/bin/sh
# Adds Rieki to your app menu (for this user only). Run from the rieki folder.
D="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$HOME/.local/share/applications"
sed "s|RIEKI_DIR|$D|g" "$D/rieki.desktop.in" > "$HOME/.local/share/applications/com.gajangi.rieki.desktop"
echo "Rieki added to your app menu."
INST
chmod 755 "$TAR/install-menu-entry.sh"
printf 'Rieki %s for Linux (x64)\n\nRun ./rieki — or ./install-menu-entry.sh to add it to your app menu.\nNeeds glibc 2.34+ and GTK 3 (Ubuntu 22.04+, Debian 12+, Fedora 35+).\nhttps://rieki.app · support@rieki.app\n' "$VER" > "$TAR/README.txt"
tar -C "$(dirname "$TAR")" -czf "$DIST/rieki-${VER}-linux-x64.tar.gz" rieki

(cd "$DIST" && sha256sum *.deb *.tar.gz > SHA256SUMS && md5sum *.deb *.tar.gz > MD5SUMS)
ls -lh "$DIST"
