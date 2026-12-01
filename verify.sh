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
  4. WebView2 Runtime ada di prefix dan tidak lebih lama dari versi yang
     terbukti baik (UI StarDesk membutuhkannya; installer StarDesk gagal
     memasangnya di Wine, jadi harus diperiksa terpisah)
  5. Uji nyala: aplikasi dijalankan; lulus bila proses service / proses
     StarDesk lain atau jendelanya terdeteksi hidup (StarDesk.exe sendiri
     adalah launcher yang keluar setelah menyalakan service-nya)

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

WEBVIEW2_KNOWN_GOOD="158.0.4370.45"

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

if [ ! -d "$WINEPREFIX/drive_c" ]; then
  skip "Pemeriksaan WebView2 dilewati: prefix belum ada."
else
  WV2_VER="$(webview2_version)"
  if [ -z "$WV2_VER" ]; then
    fail "WebView2 Runtime TIDAK ADA di prefix. UI StarDesk membutuhkannya; tanpa ini aplikasi berisiko berhenti di splash. Perbaiki dengan: stardesk-ubuntu fix-webview2"
  elif version_ge "$WV2_VER" "$WEBVIEW2_KNOWN_GOOD"; then
    pass "WebView2 Runtime ada: versi $WV2_VER"
  else
    fail "WebView2 Runtime sudah usang: terpasang $WV2_VER, yang terbukti baik $WEBVIEW2_KNOWN_GOOD. Perbarui dengan: stardesk-ubuntu fix-webview2"
  fi
fi

stardesk_alive() {
  # StarDesk.exe adalah launcher: dia menyalakan StarDeskService.exe lalu
  # keluar. Jadi tanda hidup yang benar adalah proses service / proses
  # StarDesk lain, atau jendela StarDesk yang benar-benar terbuka.
  pgrep -f 'StarDesk\.exe' >/dev/null 2>&1 && return 0
  pgrep -f -i 'StarDeskService\.exe' >/dev/null 2>&1 && return 0
  pgrep -f -i 'StarDeskLauncher\.exe' >/dev/null 2>&1 && return 0
  if command -v wmctrl >/dev/null 2>&1; then
    wmctrl -l 2>/dev/null | grep -qi 'StarDesk' && return 0
  fi
  return 1
}

if [ "$DO_LAUNCH" -eq 1 ] && [ -n "$EXE" ]; then
  if [ -z "${DISPLAY:-}" ]; then
    skip "Uji nyala dilewati: tidak ada DISPLAY (jalankan dari sesi desktop, bukan SSH murni)."
  elif stardesk_alive; then
    pass "StarDesk sudah dalam keadaan berjalan (service/proses/jendela aktif)."
  else
    LOG_FILE="$(mktemp)"
    # Client menunggu StarDeskServer sebelum melewati splash; di Wine
    # server ini tidak dihidupkan oleh service, jadi nyalakan manual.
    SERVER_EXE="$(find "$WINEPREFIX/drive_c" -iname 'StarDeskServer.exe' -type f 2>/dev/null | head -n 1 || true)"
    if [ -n "$SERVER_EXE" ] && ! pgrep -f 'StarDeskServer\.exe' >/dev/null 2>&1; then
      ( wine "$SERVER_EXE" >>"$LOG_FILE" 2>&1 & )
      sleep 3
    fi
    echo "Menjalankan StarDesk untuk uji nyala, menunggu sampai ${WAIT_SECONDS} detik..."
    wine "$EXE" >"$LOG_FILE" 2>&1 &
    ALIVE=0
    ELAPSED=0
    while [ "$ELAPSED" -lt "$WAIT_SECONDS" ]; do
      sleep 3
      ELAPSED=$((ELAPSED + 3))
      if stardesk_alive; then
        ALIVE=1
        break
      fi
    done
    if [ "$ALIVE" -eq 1 ]; then
      pass "StarDesk menyala dan tetap hidup (terdeteksi setelah ${ELAPSED} detik)."
      wineserver -k || true
    else
      mkdir -p "$DATA_DIR/logs"
      cp "$LOG_FILE" "$DATA_DIR/logs/last-verify.log"
      fail "Tidak ada proses/jendela StarDesk yang hidup setelah ${WAIT_SECONDS} detik. Log tersimpan di $DATA_DIR/logs/last-verify.log. Cuplikan terakhir:"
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
