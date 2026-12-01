#!/usr/bin/env bash
set -uo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"

usage() {
  cat <<'EOF'
Pemakaian: ./doctor.sh

Mencetak informasi diagnosa. Tidak mengubah apa pun di sistem.
Lampirkan keluaran skrip ini saat melaporkan bug.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

section() { printf '\n== %s ==\n' "$*"; }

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
echo "Diagnosa selesai. Tidak ada perubahan yang dibuat."
