#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
export WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
# Cegah Wine membuat entri menu sampah (winemenubuilder) setiap aplikasi jalan.
export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"

usage() {
  cat <<'EOF'
Pemakaian: ./run.sh

Menjalankan StarDesk yang sudah terinstall di Wine prefix repo ini.
Jalankan ./install.sh dulu jika belum install.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

command -v wine >/dev/null 2>&1 || { echo "wine tidak ditemukan. Jalankan ./install.sh dulu." >&2; exit 1; }
[ -d "$WINEPREFIX/drive_c" ] || { echo "Wine prefix tidak ditemukan di $WINEPREFIX. Jalankan ./install.sh dulu." >&2; exit 1; }

EXE="$(find "$WINEPREFIX/drive_c" -iname '*stardesk*.exe' -type f 2>/dev/null | grep -v -i 'uninstall' | head -n 1 || true)"
if [ -z "$EXE" ]; then
  EXE="$(find "$WINEPREFIX/drive_c" -iname '*stardesk*.exe' -type f 2>/dev/null | head -n 1 || true)"
fi

[ -n "$EXE" ] || { echo "File StarDesk (.exe) tidak ditemukan di prefix. Install ulang dengan ./install.sh." >&2; exit 1; }

echo "Menjalankan: $EXE"
exec wine "$EXE"
