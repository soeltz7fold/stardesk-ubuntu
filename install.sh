#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
DOWNLOAD_DIR="$DATA_DIR/downloads"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
export WINEPREFIX
# Cegah Wine membuat entri menu sampah (winemenubuilder) selama install.
export WINEDLLOVERRIDES="winemenubuilder.exe=d${WINEDLLOVERRIDES:+;$WINEDLLOVERRIDES}"
DOWNLOAD_URL="${STARDESK_DOWNLOAD_URL:-https://api.stardesk.net/api/v1/release/dl/1?channel=official}"
INSTALLER=""
FORCE=0
SKIP_WINE_INSTALL=0
DOWNLOAD_ONLY=0
NO_DOWNLOAD=0
DO_VERIFY=1

usage() {
  cat <<EOF
Pemakaian: ./install.sh [opsi]

Satu kali install: Wine, semua kebutuhan, dan StarDesk resmi diunduh
dan dipasang otomatis. Tanpa argumen apa pun.

Opsi:
  --installer PATH   Pakai file installer StarDesk (.exe) yang sudah ada,
                     lewati unduhan otomatis. Bisa juga lewat STARDESK_INSTALLER.
  --download-only    Hanya unduh dan validasi installer StarDesk, lalu berhenti.
  --no-download      Jangan unduh. Gagal jika installer tidak ditemukan lokal.
  --no-verify        Lewati verifikasi akhir (uji nyala aplikasi).
  --force            Lanjut walau bukan Ubuntu 24.04.
  --skip-wine        Lewati instalasi Wine (anggap Wine sudah terpasang).
  -h, --help         Tampilkan bantuan ini.

Sumber unduhan resmi: $DOWNLOAD_URL
Bisa diganti lewat environment STARDESK_DOWNLOAD_URL.
EOF
}

log() { printf '[%s] %s\n' "$APP_NAME" "$*"; }
die() { printf '[%s] ERROR: %s\n' "$APP_NAME" "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --installer)
      [ $# -ge 2 ] || die "--installer butuh path file"
      INSTALLER="$2"; shift 2 ;;
    --download-only) DOWNLOAD_ONLY=1; shift ;;
    --no-download) NO_DOWNLOAD=1; shift ;;
    --no-verify) DO_VERIFY=0; shift ;;
    --force) FORCE=1; shift ;;
    --skip-wine) SKIP_WINE_INSTALL=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "Opsi tidak dikenal: $1 (lihat --help)" ;;
  esac
done

INSTALLER="${INSTALLER:-${STARDESK_INSTALLER:-}}"

check_system() {
  [ "$(uname -s)" = "Linux" ] || die "Skrip ini hanya untuk Linux."
  [ "$(uname -m)" = "x86_64" ] || die "Arsitektur harus x86_64, ditemukan: $(uname -m)"

  if [ -r /etc/os-release ]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    if [ "${ID:-}" != "ubuntu" ] || [ "${VERSION_ID:-}" != "24.04" ]; then
      if [ "$FORCE" -eq 1 ]; then
        log "Peringatan: bukan Ubuntu 24.04 (${PRETTY_NAME:-tidak diketahui}), lanjut karena --force."
      else
        die "Target repo ini Ubuntu 24.04, ditemukan: ${PRETTY_NAME:-tidak diketahui}. Pakai --force untuk memaksa."
      fi
    fi
  fi

  if [ "${XDG_SESSION_TYPE:-}" = "wayland" ]; then
    log "Peringatan: sesi Wayland terdeteksi. Baca docs/wayland.md, pertimbangkan sesi Xorg untuk uji pertama."
  fi
}

validate_installer() {
  local file="$1"
  [ -f "$file" ] || return 1

  local size
  size="$(stat -c %s "$file")"
  [ "$size" -ge 10000000 ] || { log "File terlalu kecil untuk installer StarDesk ($size byte): $file"; return 1; }

  # Dua byte pertama executable Windows selalu "MZ".
  local magic
  magic="$(head -c 2 "$file")"
  [ "$magic" = "MZ" ] || { log "File bukan executable Windows (tidak diawali MZ): $file"; return 1; }

  return 0
}

download_installer() {
  mkdir -p "$DOWNLOAD_DIR"
  local target="$DOWNLOAD_DIR/StarDesk-Setup.exe"

  if [ -f "$target" ] && validate_installer "$target"; then
    log "Installer hasil unduhan sebelumnya masih valid, dipakai lagi: $target"
    INSTALLER="$target"
    return
  fi

  log "Mengunduh StarDesk resmi dari $DOWNLOAD_URL"
  log "Ukuran sekitar 100 MB, mohon tunggu..."
  if command -v curl >/dev/null 2>&1; then
    curl -fL --progress-bar -o "$target.part" "$DOWNLOAD_URL"
  else
    wget -O "$target.part" "$DOWNLOAD_URL"
  fi
  mv "$target.part" "$target"

  validate_installer "$target" || die "File hasil unduhan tidak valid sebagai installer Windows. Unduh manual dari https://www.stardesk.net/download/ lalu pakai --installer."
  log "Unduhan selesai dan valid: $target ($(stat -c %s "$target") byte)"
  INSTALLER="$target"
}

find_installer() {
  if [ -n "$INSTALLER" ]; then
    [ -f "$INSTALLER" ] || die "File installer tidak ditemukan: $INSTALLER"
    validate_installer "$INSTALLER" || die "File installer tidak valid: $INSTALLER"
    return
  fi

  local candidate
  for candidate in "$DOWNLOAD_DIR"/*.exe "$HOME"/Downloads/*[Ss]tar[Dd]esk*.exe "$HOME"/*[Ss]tar[Dd]esk*.exe; do
    if [ -f "$candidate" ] && validate_installer "$candidate"; then
      INSTALLER="$candidate"
      log "Installer ditemukan otomatis: $INSTALLER"
      return
    fi
  done

  if [ "$NO_DOWNLOAD" -eq 1 ]; then
    die "Installer StarDesk tidak ditemukan lokal dan --no-download aktif. Unduh dari https://www.stardesk.net/download/ atau jalankan tanpa --no-download."
  fi

  download_installer
}

install_wine() {
  if [ "$SKIP_WINE_INSTALL" -eq 1 ]; then
    log "Instalasi Wine dilewati (--skip-wine)."
    command -v wine >/dev/null 2>&1 || die "wine tidak ditemukan di PATH."
    return
  fi

  if command -v wine >/dev/null 2>&1 && dpkg -s winehq-stable >/dev/null 2>&1; then
    log "WineHQ Stable sudah terpasang: $(wine --version)"
    return
  fi

  log "Menginstall WineHQ Stable dan kebutuhan lain untuk Ubuntu 24.04 (noble)..."
  sudo dpkg --add-architecture i386
  sudo mkdir -pm755 /etc/apt/keyrings
  sudo wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key
  sudo wget -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources
  sudo apt update
  sudo apt install -y --install-recommends winehq-stable winetricks cabextract p7zip-full curl wget ca-certificates

  log "Wine terpasang: $(wine --version)"
}

find_installed_exe() {
  # Pintu masuk aplikasi adalah StarDesk.exe di folder StarDesk (yang
  # menampilkan splash startup), bukan StarDesk.exe di bin yang langsung
  # keluar (kode 255) bila dijalankan sendiri. Program pembantu seperti
  # stardesk-mux.exe dan StarDeskService.exe juga disingkirkan.
  local root="$WINEPREFIX/drive_c" hit
  hit="$(find "$root" -iname 'StarDesk.exe' -type f 2>/dev/null | grep -v -i '/bin/' | head -n 1 || true)"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return; fi
  hit="$(find "$root" -iname 'StarDesk.exe' -ipath '*stardesk*bin*' -type f 2>/dev/null | head -n 1 || true)"
  if [ -n "$hit" ]; then printf '%s\n' "$hit"; return; fi
  find "$root" -iname '*stardesk*.exe' -type f 2>/dev/null \
    | grep -v -i -E 'uninstall|mux|mgr|server|service|healthd|launcher|upgrade|crashpad|aria2|psexec|openconsole|cleanup|devcon|sddrvhlp|usbip|codec|webview|removeusb' \
    | head -n 1 || true
}

install_stardesk() {
  mkdir -p "$DATA_DIR" "$WINEPREFIX"

  log "Menyiapkan Wine prefix di $WINEPREFIX"
  # Matikan wineserver lama untuk prefix ini agar tidak ada sesi basi
  # dari versi Wine sebelumnya yang membuat service Wine gagal start.
  wineserver -k 2>/dev/null || true
  sleep 1
  if [ ! -d "$WINEPREFIX/drive_c" ]; then
    wineboot --init
  fi

  if [ -n "$(find_installed_exe)" ]; then
    log "StarDesk sudah terpasang di prefix ini, langkah install aplikasi dilewati."
  else
    log "Memasang StarDesk secara senyap (installer NSIS, mode /S)..."
    log "File: $INSTALLER"
    if ! wine "$INSTALLER" /S; then
      log "Mode senyap mengembalikan error, akan dicoba mode wizard."
    fi

    if [ -z "$(find_installed_exe)" ]; then
      log "Mode senyap belum menghasilkan aplikasi terpasang. Menjalankan wizard installer, ikuti sampai selesai."
      wine "$INSTALLER"
    fi

    [ -n "$(find_installed_exe)" ] || die "StarDesk tidak ditemukan di prefix setelah installer selesai. Jalankan ./doctor.sh dan buka issue dengan keluarannya."
    log "StarDesk terpasang: $(find_installed_exe)"
  fi

  log "Menyalin skrip run, launcher dan uninstall ke $DATA_DIR"
  local src_dir
  src_dir="$(cd "$(dirname "$0")" && pwd)"
  local f
  for f in run.sh launcher.sh uninstall.sh verify.sh clean-uninstall.sh; do
    if [ "$src_dir/$f" != "$DATA_DIR/$f" ] && [ -f "$src_dir/$f" ]; then
      cp "$src_dir/$f" "$DATA_DIR/$f"
    fi
    chmod +x "$DATA_DIR/$f"
  done

  if [ -x "$src_dir/launcher.sh" ]; then
    "$src_dir/launcher.sh"
  else
    log "Peringatan: launcher.sh tidak ditemukan, launcher dibuat manual lain kali dengan: stardesk-ubuntu shortcut"
  fi
}

main() {
  check_system
  find_installer

  if [ "$DOWNLOAD_ONLY" -eq 1 ]; then
    log "Mode --download-only selesai. Installer siap di: $INSTALLER"
    return
  fi

  install_wine
  install_stardesk

  if [ "$DO_VERIFY" -eq 1 ]; then
    local src_dir_main verify_rc=0
    src_dir_main="$(cd "$(dirname "$0")" && pwd)"
    if [ -x "$src_dir_main/verify.sh" ]; then
      log "Memverifikasi hasil install (uji nyala aplikasi)..."
      "$src_dir_main/verify.sh" || verify_rc=$?
      if [ "$verify_rc" -eq 1 ]; then
        die "Instalasi selesai, TAPI verifikasi gagal: StarDesk belum terbukti bisa dipakai. Lihat hasil GAGAL di atas, perbaiki, lalu jalankan: stardesk-ubuntu verify"
      fi
      if [ "$verify_rc" -eq 2 ]; then
        log "Peringatan: verifikasi belum penuh (ada uji yang dilewati). Jalankan dari sesi desktop: stardesk-ubuntu verify"
      fi
    fi
  fi

  log "Selesai dalam satu kali install dan terverifikasi. Jalankan StarDesk dengan perintah: stardesk-ubuntu run, ./run.sh, atau dari menu aplikasi: StarDesk (Wine)"
  log "Jika ada masalah, jalankan ./doctor.sh dan lampirkan keluarannya saat lapor bug."
}

main "$@"
