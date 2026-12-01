#!/usr/bin/env bash
set -uo pipefail

# Perbaikan WebView2 satu perintah.
#
# StarDesk memakai WebView2 Runtime untuk bagian UI-nya, tetapi installer
# StarDesk gagal memasangnya di Wine (proses pasca-install-nya mati), jadi
# prefix bisa tidak memiliki runtime ini dan aplikasi berisiko berhenti di
# splash. Skrip ini memeriksa kehadiran + versi runtime di prefix, dan —
# hanya setelah persetujuan eksplisit pengguna — mengunduh installer
# standalone resmi Microsoft dan memasangnya ke prefix yang sama.
#
# Versi yang terbukti baik di mesin pengguna (2 Des 2026): 158.0.4370.45.

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
export WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"

KNOWN_GOOD="158.0.4370.45"
DOWNLOAD_URL="https://go.microsoft.com/fwlink/p/?LinkId=2124701"
DOWNLOAD_DIR="$DATA_DIR/downloads"
INSTALLER="$DOWNLOAD_DIR/MicrosoftEdgeWebView2RuntimeInstallerX64.exe"
MIN_SIZE=100000000
LOG_FILE="$DATA_DIR/logs/webview2-install.log"

ASSUME_YES=0
CHECK_ONLY=0

usage() {
  cat <<'EOF'
Pemakaian: ./fix-webview2.sh [--yes] [--check]

Memeriksa WebView2 Runtime di Wine prefix StarDesk dan memperbaikinya
bila hilang atau lebih lama dari versi yang terbukti baik (158.0.4370.45).

Perbaikan = mengunduh installer standalone resmi Microsoft (sekitar
294 MB) dan memasangnya ke prefix. Perbaikan hanya berjalan setelah
kamu menyetujui secara eksplisit (prompt, atau opsi --yes).

Opsi:
  --check   Hanya laporkan status (siap / hilang / usang), tanpa mengubah apa pun.
  --yes     Anggap persetujuan sudah diberikan (lewati prompt).
  -h, --help  Tampilkan bantuan ini.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --yes) ASSUME_YES=1; shift ;;
    --check) CHECK_ONLY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done

webview2_version() {
  local appdir="$WINEPREFIX/drive_c/Program Files (x86)/Microsoft/EdgeWebView/Application"
  [ -d "$appdir" ] || return 0
  local d name best=""
  for d in "$appdir"/*/; do
    [ -d "$d" ] || continue
    name="$(basename "$d")"
    case "$name" in
      *[!0-9.]*|'') continue ;;
    esac
    best="$(printf '%s\n%s\n' "$best" "$name" | sort -V | tail -n 1)"
  done
  printf '%s\n' "$best"
}

version_ge() {
  # version_ge A B -> benar bila A >= B
  [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n 1)" = "$2" ]
}

installer_valid() {
  local f="$1"
  [ -f "$f" ] || return 1
  [ "$(stat -c %s "$f")" -ge "$MIN_SIZE" ] || return 1
  [ "$(head -c 2 "$f")" = "MZ" ] || return 1
  return 0
}

CURRENT="$(webview2_version)"

if [ -n "$CURRENT" ] && version_ge "$CURRENT" "$KNOWN_GOOD"; then
  echo "WebView2 Runtime sudah siap: versi $CURRENT (yang terbukti baik: $KNOWN_GOOD)."
  exit 0
fi

if [ -z "$CURRENT" ]; then
  echo "WebView2 Runtime TIDAK ADA di prefix: $WINEPREFIX"
else
  echo "WebView2 Runtime sudah usang: terpasang $CURRENT, yang terbukti baik $KNOWN_GOOD."
fi

if [ "$CHECK_ONLY" -eq 1 ]; then
  echo "Mode --check: tidak ada perubahan yang dibuat. Perbaiki dengan: stardesk-ubuntu fix-webview2"
  exit 1
fi

command -v wine >/dev/null 2>&1 || { echo "wine tidak ditemukan. Jalankan: stardesk-ubuntu install" >&2; exit 1; }
[ -d "$WINEPREFIX/drive_c" ] || { echo "Wine prefix belum ada di $WINEPREFIX. Jalankan: stardesk-ubuntu install" >&2; exit 1; }

if [ "$ASSUME_YES" -ne 1 ]; then
  if [ ! -t 0 ]; then
    echo "Perbaikan butuh persetujuan eksplisit. Jalankan di terminal: stardesk-ubuntu fix-webview2" >&2
    echo "atau setujui tanpa prompt: stardesk-ubuntu fix-webview2 --yes" >&2
    exit 1
  fi
  printf 'Unduh installer resmi Microsoft (sekitar 294 MB) dan pasang WebView2 Runtime ke prefix sekarang? [y/N] '
  ANSWER=""
  read -r ANSWER || true
  case "$ANSWER" in
    y|Y|ya|Ya|YA) ;;
    *) echo "Dibatalkan. Tidak ada perubahan yang dibuat."; exit 0 ;;
  esac
fi

mkdir -p "$DOWNLOAD_DIR" "$DATA_DIR/logs"

if installer_valid "$INSTALLER"; then
  echo "Installer WebView2 sudah ada di cache dan valid: $INSTALLER"
else
  echo "Mengunduh installer standalone WebView2 dari Microsoft..."
  TMP_DL="$INSTALLER.tmp"
  rm -f "$TMP_DL"
  if command -v wget >/dev/null 2>&1; then
    wget -O "$TMP_DL" "$DOWNLOAD_URL" || { rm -f "$TMP_DL"; echo "Unduhan gagal (wget)." >&2; exit 1; }
  elif command -v curl >/dev/null 2>&1; then
    curl -fL -o "$TMP_DL" "$DOWNLOAD_URL" || { rm -f "$TMP_DL"; echo "Unduhan gagal (curl)." >&2; exit 1; }
  else
    echo "wget dan curl tidak ditemukan; tidak bisa mengunduh." >&2
    exit 1
  fi
  mv "$TMP_DL" "$INSTALLER"
  installer_valid "$INSTALLER" || { echo "File hasil unduhan tidak valid (ukuran/header tidak sesuai): $INSTALLER" >&2; exit 1; }
  echo "Unduhan selesai dan valid: $(stat -c %s "$INSTALLER") byte."
fi

echo "Menghentikan sesi Wine pada prefix ini agar pemasangan bersih..."
wineserver -k >/dev/null 2>&1 || true
sleep 1

echo "Memasang WebView2 Runtime ke prefix (senyap). Log: $LOG_FILE"
if ! wine "$INSTALLER" /silent /install >> "$LOG_FILE" 2>&1; then
  echo "Installer WebView2 keluar dengan error. Lihat log: $LOG_FILE" >&2
  exit 1
fi

NEW_VERSION="$(webview2_version)"
if [ -n "$NEW_VERSION" ] && version_ge "$NEW_VERSION" "$KNOWN_GOOD"; then
  echo "Berhasil: WebView2 Runtime versi $NEW_VERSION kini terpasang di prefix."
  echo "Jalankan: stardesk-ubuntu verify"
  exit 0
fi

if [ -n "$NEW_VERSION" ]; then
  echo "Pemasangan selesai tetapi versi terdeteksi $NEW_VERSION (di bawah $KNOWN_GOOD). Lihat log: $LOG_FILE" >&2
else
  echo "Pemasangan selesai tetapi folder runtime WebView2 tidak ditemukan. Lihat log: $LOG_FILE" >&2
fi
exit 1
