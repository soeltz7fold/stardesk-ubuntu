#!/usr/bin/env bash
set -uo pipefail

# Jika skrip ini berjalan dari lokasi yang akan ikut dihapus
# (folder data atau /usr/share), salin diri ke /tmp dan jalan dari sana.
SELF_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
case "$SELF_PATH" in
  */.local/share/stardesk-ubuntu/*|/usr/share/stardesk-ubuntu/*)
    if [ -z "${STARDESK_RELOCATED:-}" ]; then
      TMP_SELF="$(mktemp /tmp/clean-uninstall.XXXXXX.sh)"
      cp "$SELF_PATH" "$TMP_SELF"
      chmod +x "$TMP_SELF"
      STARDESK_RELOCATED=1 exec bash "$TMP_SELF" "$@"
    fi
    ;;
esac

APP_NAME="stardesk-ubuntu"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
DATA_DIR="$DATA_HOME/$APP_NAME"
OPT_DIR="$HOME/.local/opt/$APP_NAME"
ASSUME_YES=0
WITH_PACKAGE=0
REMOVED=0

usage() {
  cat <<'EOF'
Pemakaian: ./clean-uninstall.sh [--yes] [--package]

Hapus BERSIH semua sisa stardesk-ubuntu di level pengguna, hal yang
tidak bisa dilakukan apt remove / apt purge:

  - Launcher menu aplikasi dan entri menu buatan Wine
  - Shortcut di Desktop dan ikon SVG
  - Folder data lengkap: Wine prefix, cache unduhan StarDesk, log, skrip
  - Salinan CLI di ~/.local/bin dan sisa clone bootstrap di ~/.local/opt
  - Cache ikon dan database aplikasi GNOME dibangun ulang setelahnya

Wine sendiri TIDAK ikut dihapus.

Opsi:
  --yes       Tanpa tanya, langsung hapus.
  --package   Sekalian purge paket .deb: sudo apt purge stardesk-ubuntu
  -h, --help  Tampilkan bantuan ini.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --yes) ASSUME_YES=1; shift ;;
    --package) WITH_PACKAGE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Opsi tidak dikenal: $1" >&2; exit 1 ;;
  esac
done

note() { printf '[%s] %s\n' "$APP_NAME" "$*"; }

rm_path() {
  if [ -e "$1" ] || [ -L "$1" ]; then
    rm -rf "$1"
    note "Dihapus: $1"
    REMOVED=$((REMOVED + 1))
  fi
}

if [ "$ASSUME_YES" -ne 1 ]; then
  echo "Ini akan menghapus SEMUA data stardesk-ubuntu di pengguna ini,"
  echo "termasuk Wine prefix dan StarDesk di dalamnya. Wine tetap terpasang."
  printf 'Lanjut? [y/N] '
  read -r answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *) echo "Dibatalkan."; exit 0 ;;
  esac
fi

# Matikan proses Wine di prefix ini agar penghapusan tidak tertahan.
if command -v wineserver >/dev/null 2>&1; then
  WINEPREFIX="$DATA_DIR/wineprefix" wineserver -k >/dev/null 2>&1 || true
fi

# 1. Launcher, entri Wine, shortcut Desktop, ikon
rm_path "$DATA_HOME/applications/stardesk-ubuntu.desktop"
if [ -d "$DATA_HOME/applications" ]; then
  while IFS= read -r -d '' f; do
    rm_path "$f"
  done < <(find "$DATA_HOME/applications" -iname "*stardesk*" -type f -print0 2>/dev/null)
fi
DESKTOP_DIR="$HOME/Desktop"
if command -v xdg-user-dir >/dev/null 2>&1; then
  DESKTOP_DIR="$(xdg-user-dir DESKTOP)"
fi
rm_path "$DESKTOP_DIR/StarDesk (Wine).desktop"
if [ -d "$DESKTOP_DIR" ]; then
  while IFS= read -r -d '' f; do
    rm_path "$f"
  done < <(find "$DESKTOP_DIR" -maxdepth 1 -iname "*stardesk*" -type f -print0 2>/dev/null)
fi
rm_path "$DATA_HOME/icons/hicolor/scalable/apps/stardesk-ubuntu.svg"

# 2. CLI salinan make install dan sisa clone bootstrap
rm_path "$HOME/.local/bin/stardesk-ubuntu"
rm_path "$OPT_DIR"

# 3. Folder data lengkap (prefix, unduhan, log, salinan skrip)
rm_path "$DATA_DIR"

# 4. Bangun ulang cache ikon dan database aplikasi
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$DATA_HOME/applications" >/dev/null 2>&1 || true
  note "Database aplikasi dibangun ulang."
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1 && [ -d "$DATA_HOME/icons/hicolor" ]; then
  gtk-update-icon-cache -f -t "$DATA_HOME/icons/hicolor" >/dev/null 2>&1 || true
  note "Cache ikon dibangun ulang."
fi
touch "$DATA_HOME/applications" 2>/dev/null || true

# 5. Opsional: purge paket .deb sekalian (dijalankan terakhir)
if [ "$WITH_PACKAGE" -eq 1 ]; then
  if dpkg -s stardesk-ubuntu >/dev/null 2>&1; then
    note "Menjalankan sudo apt purge stardesk-ubuntu ..."
    sudo apt purge -y stardesk-ubuntu || note "Peringatan: apt purge gagal, jalankan manual: sudo apt purge stardesk-ubuntu"
  else
    note "Paket stardesk-ubuntu tidak terpasang, langkah purge dilewati."
  fi
fi

note "Selesai. Total item dihapus: $REMOVED."
note "Jika ikon masih tampil di menu, restart GNOME Shell (X11: Alt+F2, ketik r, Enter) atau logout-login sekali."
