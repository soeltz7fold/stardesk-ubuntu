#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
PURGE_PREFIX=0
ASSUME_YES=0

usage() {
  cat <<'EOF'
Pemakaian: ./uninstall.sh [--purge-prefix] [--yes]

Menghapus launcher dan skrip repo ini.
Wine TIDAK ikut dihapus, karena Wine bisa dipakai aplikasi lain.

Opsi:
  --purge-prefix   Ikut hapus Wine prefix StarDesk (semua data StarDesk di prefix hilang).
  --yes            Tidak bertanya konfirmasi.
  -h, --help       Tampilkan bantuan ini.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --purge-prefix) PURGE_PREFIX=1; shift ;;
    --yes) ASSUME_YES=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done

if [ "$ASSUME_YES" -ne 1 ]; then
  printf 'Hapus launcher StarDesk (Wine)? [y/N] '
  read -r answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *) echo "Dibatalkan."; exit 0 ;;
  esac
fi

apps_dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
rm -f "$apps_dir/stardesk-ubuntu.desktop"
desktop_dir="$HOME/Desktop"
if command -v xdg-user-dir >/dev/null 2>&1; then
  desktop_dir="$(xdg-user-dir DESKTOP)"
fi
rm -f "$desktop_dir/StarDesk (Wine).desktop"
rm -f "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/stardesk-ubuntu.svg"
echo "Launcher menu aplikasi, shortcut Desktop, dan ikon dihapus."

if [ "$PURGE_PREFIX" -eq 1 ]; then
  rm -rf "$WINEPREFIX"
  rm -f "$DATA_DIR/run.sh" "$DATA_DIR/uninstall.sh"
  echo "Wine prefix dihapus: $WINEPREFIX"
else
  echo "Wine prefix dipertahankan di: $WINEPREFIX"
  echo "Pakai --purge-prefix jika ingin menghapusnya juga."
fi

echo "Selesai. Wine dan repository WineHQ tidak diubah."
echo "Untuk hapus bersih total (termasuk cache, log, dan rebuild cache ikon): stardesk-ubuntu clean-uninstall"
