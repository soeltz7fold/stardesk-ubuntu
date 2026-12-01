#!/usr/bin/env bash
set -uo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"

usage() {
  cat <<'EOF'
Pemakaian: ./doctor.sh

Mencetak informasi diagnosa. Tidak mengubah apa pun di sistem, dengan
satu pengecualian: bila WebView2 Runtime hilang/usang, kamu akan DITANYA
apakah mau memperbaikinya sekarang; perbaikan hanya jalan bila kamu
menyetujui. Lampirkan keluaran skrip ini saat melaporkan bug.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

section() { printf '\n== %s ==\n' "$*"; }

WEBVIEW2_KNOWN_GOOD="158.0.4370.45"
FIX_RAN=0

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

webview2_offer_fix() {
  echo "Perbaikan satu perintah: stardesk-ubuntu fix-webview2"
  [ -t 0 ] || return 0
  local fix_script
  fix_script="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/fix-webview2.sh"
  [ -f "$fix_script" ] || return 0
  printf 'Perbaiki WebView2 sekarang? [y/N] '
  local answer=""
  read -r answer || return 0
  case "$answer" in
    y|Y|ya|Ya|YA)
      if "$fix_script" --yes; then
        FIX_RAN=1
      else
        echo "Perbaikan WebView2 gagal; lihat pesan di atas."
      fi
      ;;
    *) echo "Dilewati. Tidak ada perubahan." ;;
  esac
}

section "Sistem"
if [ -r /etc/os-release ]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  echo "OS: ${PRETTY_NAME:-tidak diketahui}"
fi
echo "Kernel: $(uname -r)"
echo "Arsitektur: $(uname -m)"
echo "Sesi: ${XDG_SESSION_TYPE:-tidak diketahui} / Desktop: ${XDG_CURRENT_DESKTOP:-tidak diketahui}"

section "Wine"
if command -v wine >/dev/null 2>&1; then
  echo "Wine: $(wine --version 2>/dev/null || echo tidak diketahui)"
else
  echo "Wine: TIDAK TERPASANG"
fi
if command -v winetricks >/dev/null 2>&1; then
  echo "Winetricks: terpasang"
else
  echo "Winetricks: tidak terpasang"
fi
echo "Wine prefix: $WINEPREFIX"
if [ -d "$WINEPREFIX/drive_c" ]; then
  echo "Prefix: ada"
  find "$WINEPREFIX/drive_c" -iname '*stardesk*.exe' -type f 2>/dev/null | sed 's/^/StarDesk exe: /' || true
else
  echo "Prefix: BELUM ADA (jalankan ./install.sh)"
fi

section "WebView2"
WV2_VER="$(webview2_version)"
if [ ! -d "$WINEPREFIX/drive_c" ]; then
  echo "WebView2 Runtime: belum bisa diperiksa (prefix belum ada)"
elif [ -z "$WV2_VER" ]; then
  echo "WebView2 Runtime: TIDAK ADA di prefix (UI StarDesk membutuhkannya; tanpanya aplikasi berisiko berhenti di splash)"
  webview2_offer_fix
elif version_ge "$WV2_VER" "$WEBVIEW2_KNOWN_GOOD"; then
  echo "WebView2 Runtime: ada, versi $WV2_VER (siap)"
else
  echo "WebView2 Runtime: ada, versi $WV2_VER (usang; yang terbukti baik $WEBVIEW2_KNOWN_GOOD)"
  webview2_offer_fix
fi

section "Grafis dan audio"
if command -v vulkaninfo >/dev/null 2>&1; then
  vulkaninfo --summary 2>/dev/null | grep -E 'deviceName|driverName|apiVersion' | head -n 5 || echo "Vulkan: tidak terbaca"
else
  echo "Vulkan: vulkaninfo tidak terpasang (opsional, paket vulkan-tools)"
fi
if command -v pactl >/dev/null 2>&1; then
  echo "Audio server: $(pactl info 2>/dev/null | grep 'Server Name' || echo tidak terbaca)"
else
  echo "Audio: pactl tidak ditemukan"
fi

section "Launcher"
APPS_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/applications/stardesk-ubuntu.desktop"
if [ -f "$APPS_FILE" ]; then
  echo "Menu aplikasi: ada ($APPS_FILE)"
else
  echo "Menu aplikasi: BELUM ADA (buat dengan: stardesk-ubuntu shortcut)"
fi
DESKTOP_DIR="$HOME/Desktop"
if command -v xdg-user-dir >/dev/null 2>&1; then
  DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
fi
if [ -f "$DESKTOP_DIR/StarDesk (Wine).desktop" ]; then
  echo "Shortcut Desktop: ada"
else
  echo "Shortcut Desktop: BELUM ADA (buat dengan: stardesk-ubuntu shortcut)"
fi
if [ -f "${XDG_DATA_HOME:-$HOME/.local/share}/icons/hicolor/scalable/apps/stardesk-ubuntu.svg" ]; then
  echo "Ikon: ada"
else
  echo "Ikon: BELUM ADA"
fi

section "Log"
RUN_LOG="${XDG_DATA_HOME:-$HOME/.local/share}/stardesk-ubuntu/logs/run.log"
if [ -f "$RUN_LOG" ]; then
  echo "Log run: $RUN_LOG ($(stat -c %s "$RUN_LOG") byte)"
  echo "5 baris terakhir:"
  tail -n 5 "$RUN_LOG" | sed 's/^/  /'
else
  echo "Log run: BELUM ADA (dibuat saat StarDesk dijalankan, lihat dengan: stardesk-ubuntu log)"
fi

section "Ruang disk"
df -h "$HOME" | tail -n 1

echo
if [ "$FIX_RAN" -eq 1 ]; then
  echo "Diagnosa selesai. Perbaikan WebView2 dijalankan atas persetujuanmu."
else
  echo "Diagnosa selesai. Tidak ada perubahan yang dibuat."
fi
