#!/usr/bin/env bash
set -uo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
export WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
# Cegah Wine membuat entri menu sampah (winemenubuilder) setiap aplikasi jalan.
export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"

LOG_DIR="$DATA_DIR/logs"
LOG_FILE="$LOG_DIR/run.log"
mkdir -p "$LOG_DIR"
# Rotasi sederhana: log lama di atas 5 MB digeser sekali.
if [ -f "$LOG_FILE" ] && [ "$(stat -c %s "$LOG_FILE")" -gt 5242880 ]; then
  mv "$LOG_FILE" "$LOG_FILE.1"
fi

log_line() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >> "$LOG_FILE"
}

fail() {
  echo "$1" >&2
  log_line "ERROR: $1"
  log_line "Log lengkap: $LOG_FILE"
  if [ -n "${DISPLAY:-}" ] && command -v zenity >/dev/null 2>&1; then
    zenity --error --title="StarDesk (Wine)" \
      --text="$1\n\nDetail teknis tersimpan di log:\n$LOG_FILE\n\nLihat dengan perintah: stardesk-ubuntu log" \
      >/dev/null 2>&1 || true
  fi
  exit 1
}

usage() {
  cat <<'EOF'
Pemakaian: ./run.sh

Menjalankan StarDesk yang sudah terinstall di Wine prefix repo ini.
Semua keluaran Wine dan error dicatat ke:
  ~/.local/share/stardesk-ubuntu/logs/run.log
Lihat log terakhir dengan: stardesk-ubuntu log
Jalankan ./install.sh dulu jika belum install.
EOF
}

if [ "${1:-}" = "-h" ] || [ "${1:-}" = "--help" ]; then
  usage
  exit 0
fi

log_line "=== Sesi run dimulai ==="
log_line "DISPLAY=${DISPLAY:-kosong} Sesi=${XDG_SESSION_TYPE:-?} Desktop=${XDG_CURRENT_DESKTOP:-?}"

command -v wine >/dev/null 2>&1 || fail "wine tidak ditemukan. Jalankan stardesk-ubuntu install dulu."
[ -d "$WINEPREFIX/drive_c" ] || fail "Wine prefix tidak ditemukan di $WINEPREFIX. Jalankan stardesk-ubuntu install dulu."

# Installer StarDesk menulis shortcut Windows (StarDesk.lnk) ke Desktop
# Linux lewat integrasi folder Wine. Ikon .lnk itu melewati run.sh
# (tanpa StarDeskServer) dan berhenti di splash; hapus diam-diam tiap
# run agar Desktop hanya punya ikon StarDesk (Wine).
RUN_DESKTOP_DIR="$HOME/Desktop"
if command -v xdg-user-dir >/dev/null 2>&1; then
  RUN_DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
fi
if [ -d "$RUN_DESKTOP_DIR" ]; then
  find "$RUN_DESKTOP_DIR" -maxdepth 1 -iname '*stardesk*.lnk' -type f -delete 2>/dev/null || true
fi

find_main_exe() {
  # Pintu masuk: StarDesk.exe di folder StarDesk (bukan yang di bin, yang
  # langsung keluar sendiri). Singkirkan program pembantu (mux, service,
  # server, healthd, launcher, upgrade, uninstall).
  local root="$WINEPREFIX/drive_c" hit
  hit="$(find "$root" -iname 'StarDesk.exe' -type f 2>/dev/null | grep -v -i '/bin/' | head -n 1 || true)"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return; fi
  hit="$(find "$root" -iname 'StarDesk.exe' -ipath '*stardesk*bin*' -type f 2>/dev/null | head -n 1 || true)"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return; fi
  find "$root" -iname '*stardesk*.exe' -type f 2>/dev/null \
    | grep -v -i -E 'uninstall|mux|mgr|server|service|healthd|launcher|upgrade|crashpad|aria2|psexec|openconsole|cleanup|devcon|sddrvhlp|usbip|codec|webview|removeusb' \
    | head -n 1 || true
}

EXE="$(find_main_exe)"

[ -n "$EXE" ] || fail "File StarDesk (.exe) tidak ditemukan di prefix. Artinya StarDesk belum terpasang. Jalankan stardesk-ubuntu install sampai selesai."

ensure_server() {
  # Di Windows, StarDeskService menghidupkan StarDeskServer.exe, dan client
  # menunggu server itu sebelum melewati splash. Di Wine service tidak bisa
  # melahirkan proses ke sesi user (WTS hanya semi-stub), jadi server tidak
  # pernah jalan dan client menunggu selamanya di splash. Karena itu server
  # dijalankan manual di sini bila belum jalan. Terbukti di mesin pengguna
  # 2026-12-02: begitu StarDeskServer jalan, menu utama StarDesk muncul.
  if pgrep -f 'StarDeskServer\.exe' >/dev/null 2>&1; then
    log_line "StarDeskServer sudah berjalan."
    return 0
  fi
  local server_exe
  server_exe="$(find "$WINEPREFIX/drive_c" -iname 'StarDeskServer.exe' -type f 2>/dev/null | head -n 1 || true)"
  if [ -z "$server_exe" ]; then
    log_line "StarDeskServer.exe tidak ditemukan di prefix; lanjut tanpa server."
    return 0
  fi
  log_line "Menjalankan StarDeskServer: $server_exe"
  ( wine "$server_exe" >> "$LOG_FILE" 2>&1 & )
  sleep 3
}
ensure_server

log_line "Wine: $(wine --version 2>/dev/null)"
log_line "Exe: $EXE"
echo "Menjalankan: $EXE"
echo "Log: $LOG_FILE"

START_TS="$(date +%s)"
wine "$EXE" >> "$LOG_FILE" 2>&1 &
WINE_PID=$!
wait "$WINE_PID"
RC=$?
DUR=$(( $(date +%s) - START_TS ))
log_line "StarDesk berhenti. Kode keluar: $RC, durasi jalan: ${DUR} detik."

if [ "$RC" -ne 0 ]; then
  # StarDesk.exe adalah launcher yang menyerahkan kerja ke service-nya.
  # Jika service / jendela StarDesk tetap hidup, itu sukses, bukan gagal.
  if pgrep -f -i 'StarDeskService\.exe' >/dev/null 2>&1 || pgrep -f 'StarDesk\.exe' >/dev/null 2>&1; then
    log_line "Launcher keluar dengan kode $RC setelah ${DUR} detik, tapi StarDesk tetap berjalan (service/proses aktif). Dianggap sukses."
    echo "StarDesk berjalan. Jika jendelanya belum terlihat, periksa daftar jendela / system tray."
    exit 0
  fi
  fail "StarDesk gagal berjalan normal (kode keluar $RC, hanya ${DUR} detik). Kemungkinan penyebab ada di log."
fi

exit 0
