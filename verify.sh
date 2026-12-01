#!/usr/bin/env bash
set -uo pipefail

DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/stardesk-ubuntu"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
export WINEPREFIX
export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
DO_LAUNCH=1
WAIT_SECONDS=15
FAILED=0
SKIPPED=0

usage() {
  cat <<'EOF'
Pemakaian: ./verify.sh [--no-launch] [--wait DETIK]

Memastikan StarDesk benar-benar bisa dipakai, bukan cuma terpasang:
  1. Wine tersedia
  2. Wine prefix ada
  3. File aplikasi StarDesk ditemukan di prefix
  4. Uji nyala: aplikasi dijalankan, harus tetap hidup selama masa tunggu

Kode keluar: 0 = semua lulus, 1 = ada yang gagal, 2 = ada uji yang dilewati.

Opsi:
  --no-launch   Lewati uji nyala (hanya cek file).
  --wait N      Lama uji nyala dalam detik (bawaan 15).
  -h, --help    Tampilkan bantuan ini.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --no-launch) DO_LAUNCH=0; shift ;;
    --wait)
      [ $# -ge 2 ] || { echo "--wait butuh angka detik" >&2; exit 1; }
      WAIT_SECONDS="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done

pass() { printf '  LULUS  %s\n' "$*"; }
fail() { printf '  GAGAL  %s\n' "$*"; FAILED=1; }
skip() { printf '  LEWAT  %s\n' "$*"; SKIPPED=1; }

find_exe() {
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

echo "== Verifikasi StarDesk (Wine) =="

if command -v wine >/dev/null 2>&1; then
  pass "Wine tersedia: $(wine --version 2>/dev/null)"
else
  fail "Wine tidak ditemukan. Jalankan: stardesk-ubuntu install"
fi

if [ -d "$WINEPREFIX/drive_c" ]; then
  pass "Wine prefix ada: $WINEPREFIX"
else
  fail "Wine prefix belum ada: $WINEPREFIX"
fi

EXE="$(find_exe)"
if [ -n "$EXE" ]; then
  pass "Aplikasi StarDesk ditemukan: $EXE"
else
  fail "Aplikasi StarDesk tidak ditemukan di prefix."
fi

if [ "$DO_LAUNCH" -eq 1 ] && [ -n "$EXE" ]; then
  if [ -z "${DISPLAY:-}" ]; then
    skip "Uji nyala dilewati: tidak ada DISPLAY (jalankan dari sesi desktop, bukan SSH murni)."
  else
    LOG_FILE="$(mktemp)"
    echo "Menjalankan StarDesk untuk uji nyala selama ${WAIT_SECONDS} detik..."
    wine "$EXE" >"$LOG_FILE" 2>&1 &
    sleep "$WAIT_SECONDS"
    EXE_BASE="$(basename "$EXE")"
    if pgrep -f "$EXE_BASE" >/dev/null 2>&1; then
      pass "Aplikasi menyala dan tetap hidup selama ${WAIT_SECONDS} detik."
      pkill -f "$EXE_BASE" || true
      sleep 1
      wineserver -k || true
    else
      mkdir -p "$DATA_DIR/logs"
      cp "$LOG_FILE" "$DATA_DIR/logs/last-verify.log"
      fail "Aplikasi mati sebelum ${WAIT_SECONDS} detik. Log tersimpan di $DATA_DIR/logs/last-verify.log. Cuplikan terakhir:"
      tail -n 15 "$LOG_FILE" | sed 's/^/    /'
    fi
    rm -f "$LOG_FILE"
  fi
elif [ "$DO_LAUNCH" -eq 0 ]; then
  skip "Uji nyala dilewati atas permintaan (--no-launch)."
fi

echo
if [ "$FAILED" -eq 1 ]; then
  echo "HASIL: BELUM SIAP PAKAI. Perbaiki yang GAGAL di atas, lalu jalankan verify lagi."
  exit 1
fi
if [ "$SKIPPED" -eq 1 ]; then
  echo "HASIL: Terpasang, tapi belum terverifikasi penuh (ada uji yang dilewati)."
  exit 2
fi
echo "HASIL: SIAP PAKAI. StarDesk terpasang dan terbukti bisa menyala."
exit 0
