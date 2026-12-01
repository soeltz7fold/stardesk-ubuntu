#!/usr/bin/env bash
set -euo pipefail

APP_NAME="stardesk-ubuntu"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DESKTOP_ONLY=0
NO_DESKTOP=0

usage() {
  cat <<'EOF'
Pemakaian: ./launcher.sh [--no-desktop] [--desktop-only]

Membuat launcher StarDesk (Wine) lengkap dengan ikon:
  1. Di menu aplikasi (Activities / Show Apps): ~/.local/share/applications/
  2. Shortcut di Desktop yang bisa diklik dua kali: ~/Desktop/

Opsi:
  --no-desktop    Hanya buat launcher di menu aplikasi.
  --desktop-only  Hanya buat shortcut di Desktop.
  -h, --help      Tampilkan bantuan ini.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --no-desktop) NO_DESKTOP=1; shift ;;
    --desktop-only) DESKTOP_ONLY=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done

log() { printf '[%s] %s\n' "$APP_NAME" "$*"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

find_exec() {
  if command -v stardesk-ubuntu >/dev/null 2>&1; then
    command -v stardesk-ubuntu
  elif [ -x "$SCRIPT_DIR/stardesk-ubuntu" ]; then
    echo "$SCRIPT_DIR/stardesk-ubuntu"
  elif [ -x "$HOME/.local/bin/stardesk-ubuntu" ]; then
    echo "$HOME/.local/bin/stardesk-ubuntu"
  elif [ -x "/usr/bin/stardesk-ubuntu" ]; then
    echo "/usr/bin/stardesk-ubuntu"
  else
    echo "stardesk-ubuntu"
  fi
}

EXEC_PATH="$(find_exec)"

write_icon() {
  local icon_dir="$DATA_HOME/icons/hicolor/scalable/apps"
  mkdir -p "$icon_dir"
  cat > "$icon_dir/stardesk-ubuntu.svg" <<'EOF'
<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
  <rect x="10" y="18" width="108" height="76" rx="10" fill="#2b2b3a"/>
  <rect x="18" y="26" width="92" height="60" rx="6" fill="#3d7bfd"/>
  <path d="M64 38l5.7 11.6 12.8 1.9-9.3 9 2.2 12.7L64 67.2l-11.4 6-2.2-12.7-9.3-9 12.8-1.9z" fill="#ffd93b"/>
  <rect x="56" y="94" width="16" height="10" fill="#2b2b3a"/>
  <rect x="42" y="104" width="44" height="6" rx="3" fill="#2b2b3a"/>
</svg>
EOF
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -t "$DATA_HOME/icons/hicolor" || true
  fi
}

write_desktop_file() {
  local target="$1"
  mkdir -p "$(dirname "$target")"
  cat > "$target" <<EOF
[Desktop Entry]
Type=Application
Name=StarDesk (Wine)
Comment=StarDesk resmi lewat Wine di Ubuntu 24.04
Exec=$EXEC_PATH run
Icon=stardesk-ubuntu
Terminal=false
StartupNotify=true
Categories=Network;RemoteAccess;
Actions=doctor;log;

[Desktop Action doctor]
Name=Cek Kondisi (Doctor)
Exec=$EXEC_PATH doctor
Terminal=true

[Desktop Action log]
Name=Lihat Log Terakhir
Exec=$EXEC_PATH log
Terminal=true
EOF
  chmod +x "$target"
}

desktop_dir() {
  if command -v xdg-user-dir >/dev/null 2>&1; then
    xdg-user-dir DESKTOP
  else
    echo "$HOME/Desktop"
  fi
}

write_icon

# Bersihkan entri menu buatan Wine (winemenubuilder) agar hanya ada
# satu launcher resmi. Hanya menyentuh folder wine/ milik Wine.
if [ -d "$DATA_HOME/applications/wine" ]; then
  find "$DATA_HOME/applications/wine" -iname "*stardesk*" -type f -delete 2>/dev/null || true
fi

# Installer StarDesk menulis shortcut Windows (StarDesk.lnk) ke folder
# Desktop Wine, yang terpetakan ke Desktop Linux asli, sehingga di
# Desktop muncul dua ikon StarDesk. Ikon .lnk itu menjalankan StarDesk
# tanpa run.sh (tanpa StarDeskServer) dan berhenti di splash; hapus agar
# satu-satunya pintu adalah launcher StarDesk (Wine).
LNK_DESKTOP_DIR="$(desktop_dir)"
if [ -d "$LNK_DESKTOP_DIR" ]; then
  stray_lnk="$(find "$LNK_DESKTOP_DIR" -maxdepth 1 -iname '*stardesk*.lnk' -type f 2>/dev/null || true)"
  if [ -n "$stray_lnk" ]; then
    printf '%s\n' "$stray_lnk" | while IFS= read -r lnk_file; do
      rm -f "$lnk_file"
    done
    log "Shortcut Windows StarDesk (.lnk) di Desktop dihapus; gunakan ikon StarDesk (Wine)."
  fi
fi

APPS_FILE="$DATA_HOME/applications/stardesk-ubuntu.desktop"
if [ "$DESKTOP_ONLY" -ne 1 ]; then
  write_desktop_file "$APPS_FILE"
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DATA_HOME/applications" || true
  fi
  log "Launcher menu aplikasi dibuat: $APPS_FILE"
  log "Cari 'StarDesk' di Activities / Show Apps."
fi

if [ "$NO_DESKTOP" -ne 1 ]; then
  DESKTOP_DIR="$(desktop_dir)"
  DESKTOP_FILE="$DESKTOP_DIR/StarDesk (Wine).desktop"
  write_desktop_file "$DESKTOP_FILE"
  if command -v gio >/dev/null 2>&1; then
    gio set "$DESKTOP_FILE" metadata::trusted true || true
  fi
  log "Shortcut Desktop dibuat: $DESKTOP_FILE"
  log "Jika GNOME masih menandainya belum dipercaya, klik kanan file itu lalu pilih 'Allow Launching'."
fi
