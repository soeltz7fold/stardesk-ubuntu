#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
DOWNLOAD_DIR="$DATA_DIR/downloads"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
export WINEPREFIX
DOWNLOAD_URL="${STARDESK_DOWNLOAD_URL:-https://api.stardesk.net/api/v1/release/dl/1?channel=official}"
INSTALLER=""
FORCE=0
SKIP_WINE_INSTALL=0
DOWNLOAD_ONLY=0
NO_DOWNLOAD=0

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
  find "$WINEPREFIX/drive_c" -iname '*stardesk*.exe' -type f 2>/dev/null | grep -v -i 'uninstall' | head -n 1 || true
}

install_stardesk() {
  mkdir -p "$DATA_DIR" "$WINEPREFIX"

  log "Menyiapkan Wine prefix di $WINEPREFIX"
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

  log "Menyalin skrip run dan uninstall ke $DATA_DIR"
  local src_dir
  src_dir="$(cd "$(dirname "$0")" && pwd)"
  if [ "$src_dir/run.sh" != "$DATA_DIR/run.sh" ]; then
    cp "$src_dir/run.sh" "$DATA_DIR/run.sh"
  fi
  if [ "$src_dir/uninstall.sh" != "$DATA_DIR/uninstall.sh" ]; then
    cp "$src_dir/uninstall.sh" "$DATA_DIR/uninstall.sh"
  fi
  chmod +x "$DATA_DIR/run.sh" "$DATA_DIR/uninstall.sh"

  local apps_dir desktop_file
  apps_dir="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
  desktop_file="$apps_dir/stardesk-ubuntu.desktop"
  mkdir -p "$apps_dir"
  cat > "$desktop_file" <<EOF
[Desktop Entry]
Type=Application
Name=StarDesk (Wine)
Comment=StarDesk resmi lewat Wine di Ubuntu 24.04
Exec=$DATA_DIR/run.sh
Terminal=false
Categories=Network;RemoteAccess;
EOF
  chmod +x "$desktop_file"
  log "Launcher dibuat: $desktop_file"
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
  log "Selesai dalam satu kali install. Jalankan StarDesk dengan perintah: stardesk-ubuntu run, ./run.sh, atau dari menu aplikasi: StarDesk (Wine)"
  log "Jika ada masalah, jalankan ./doctor.sh dan lampirkan keluarannya saat lapor bug."
}

main "$@"
