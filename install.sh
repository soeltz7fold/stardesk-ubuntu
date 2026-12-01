#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/$APP_NAME"
WINEPREFIX="${WINEPREFIX:-$DATA_DIR/wineprefix}"
export WINEPREFIX
INSTALLER=""
FORCE=0
SKIP_WINE_INSTALL=0

usage() {
  cat <<'EOF'
Pemakaian: ./install.sh --installer /path/ke/StarDesk.exe [opsi]

Opsi:
  --installer PATH   File installer StarDesk untuk Windows (.exe).
                     Bisa juga lewat environment STARDESK_INSTALLER.
  --force            Lanjut walau bukan Ubuntu 24.04.
  --skip-wine        Lewati instalasi Wine (anggap Wine sudah terpasang).
  -h, --help         Tampilkan bantuan ini.

Unduh installer dari halaman resmi: https://www.stardesk.net/download/
EOF
}

log() { printf '[%s] %s\n' "$APP_NAME" "$*"; }
die() { printf '[%s] ERROR: %s\n' "$APP_NAME" "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
  case "$1" in
    --installer)
      [ $# -ge 2 ] || die "--installer butuh path file"
      INSTALLER="$2"; shift 2 ;;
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

find_installer() {
  if [ -n "$INSTALLER" ]; then
    [ -f "$INSTALLER" ] || die "File installer tidak ditemukan: $INSTALLER"
    return
  fi

  local candidate
  for candidate in "$HOME"/Downloads/*[Ss]tar[Dd]esk*.exe "$HOME"/*[Ss]tar[Dd]esk*.exe; do
    if [ -f "$candidate" ]; then
      INSTALLER="$candidate"
      log "Installer ditemukan otomatis: $INSTALLER"
      return
    fi
  done

  die "Installer StarDesk belum diberikan. Unduh dari https://www.stardesk.net/download/ lalu jalankan: ./install.sh --installer /path/ke/file.exe"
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

  log "Menginstall WineHQ Stable untuk Ubuntu 24.04 (noble)..."
  sudo dpkg --add-architecture i386
  sudo mkdir -pm755 /etc/apt/keyrings
  sudo wget -O /etc/apt/keyrings/winehq-archive.key https://dl.winehq.org/wine-builds/winehq.key
  sudo wget -NP /etc/apt/sources.list.d/ https://dl.winehq.org/wine-builds/ubuntu/dists/noble/winehq-noble.sources
  sudo apt update
  sudo apt install -y --install-recommends winehq-stable winetricks cabextract p7zip-full

  log "Wine terpasang: $(wine --version)"
}

install_stardesk() {
  mkdir -p "$DATA_DIR" "$WINEPREFIX"

  log "Menyiapkan Wine prefix di $WINEPREFIX"
  if [ ! -d "$WINEPREFIX/drive_c" ]; then
    wineboot --init
  fi

  log "Menjalankan installer StarDesk. Ikuti wizard instalasinya sampai selesai."
  log "File: $INSTALLER"
  wine "$INSTALLER"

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
  install_wine
  install_stardesk
  log "Selesai. Jalankan StarDesk dengan ./run.sh atau dari menu aplikasi: StarDesk (Wine)"
  log "Jika ada masalah, jalankan ./doctor.sh dan lampirkan keluarannya saat lapor bug."
}

main "$@"
