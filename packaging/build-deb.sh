#!/usr/bin/env bash
set -euo pipefail

# Membangun paket .deb stardesk-ubuntu dari isi repo.
# Hasil: dist/stardesk-ubuntu_<versi>_all.deb

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VERSION="$(tr -d '[:space:]' < "$ROOT/VERSION")"
OUT_DIR="${1:-$ROOT/dist}"
PKG_DIR="$(mktemp -d)"
trap 'rm -rf "$PKG_DIR"' EXIT

command -v dpkg-deb >/dev/null 2>&1 || { echo "dpkg-deb tidak ditemukan." >&2; exit 1; }

mkdir -p "$PKG_DIR/DEBIAN" \
         "$PKG_DIR/usr/bin" \
         "$PKG_DIR/usr/share/stardesk-ubuntu" \
         "$PKG_DIR/usr/share/doc/stardesk-ubuntu"
chmod 0755 "$PKG_DIR" "$PKG_DIR/DEBIAN"

sed "s/@VERSION@/$VERSION/" "$ROOT/packaging/control" > "$PKG_DIR/DEBIAN/control"

install -m 0755 "$ROOT/stardesk-ubuntu" "$PKG_DIR/usr/bin/stardesk-ubuntu"

for f in install.sh run.sh doctor.sh uninstall.sh launcher.sh verify.sh clean-uninstall.sh fix-webview2.sh VERSION; do
  install -m 0755 "$ROOT/$f" "$PKG_DIR/usr/share/stardesk-ubuntu/$f"
done
# Skrip di /usr/share tidak perlu executable bit untuk dipanggil lewat path,
# tetapi install.sh dan teman-temannya dipanggil langsung oleh CLI.
install -m 0644 "$ROOT/README.md" "$PKG_DIR/usr/share/doc/stardesk-ubuntu/README.md"
cp -r "$ROOT/docs" "$PKG_DIR/usr/share/doc/stardesk-ubuntu/docs"

find "$PKG_DIR" -type d -exec chmod 0755 {} +

mkdir -p "$OUT_DIR"
DEB_FILE="$OUT_DIR/stardesk-ubuntu_${VERSION}_all.deb"
dpkg-deb --build --root-owner-group "$PKG_DIR" "$DEB_FILE"

echo "Paket dibuat: $DEB_FILE"
dpkg-deb --info "$DEB_FILE"
