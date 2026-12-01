#!/usr/bin/env bash
set -euo pipefail

# Bootstrap satu baris untuk stardesk-ubuntu.
#
#   curl -fsSL https://raw.githubusercontent.com/soeltz7fold/stardesk-ubuntu/main/bootstrap.sh | bash -s -- --installer ~/Downloads/StarDesk.exe
#
# Skrip ini mengunduh repo ke ~/.local/opt/stardesk-ubuntu lalu menjalankan
# install.sh di sana. Semua argumen diteruskan ke install.sh.

REPO_URL="https://github.com/soeltz7fold/stardesk-ubuntu.git"
SRC_DIR="${STARDESK_SRC_DIR:-$HOME/.local/opt/stardesk-ubuntu}"

usage() {
  cat <<'EOF'
Pemakaian: bootstrap.sh [opsi install.sh]

Mengunduh (atau memperbarui) repo stardesk-ubuntu ke ~/.local/opt/stardesk-ubuntu,
lalu menjalankan install.sh. Tanpa argumen pun cukup: Wine, kebutuhan, dan
StarDesk resmi akan diunduh dan dipasang otomatis dalam satu kali jalan.
Semua argumen diteruskan ke install.sh. Lihat install.sh --help untuk opsi.
EOF
}

case "${1:-}" in
  -h|--help) usage; exit 0 ;;
esac

if ! command -v git >/dev/null 2>&1; then
  echo "git belum terpasang, menginstall git..."
  sudo apt update
  sudo apt install -y git
fi

if [ -d "$SRC_DIR/.git" ]; then
  echo "Memperbarui repo di $SRC_DIR"
  git -C "$SRC_DIR" pull --ff-only
elif [ -e "$SRC_DIR" ]; then
  echo "ERROR: $SRC_DIR sudah ada tetapi bukan clone git. Pindahkan dulu folder itu, atau set STARDESK_SRC_DIR ke lokasi lain." >&2
  exit 1
else
  echo "Mengunduh repo ke $SRC_DIR"
  mkdir -p "$(dirname "$SRC_DIR")"
  git clone "$REPO_URL" "$SRC_DIR"
fi

chmod +x "$SRC_DIR"/*.sh "$SRC_DIR/stardesk-ubuntu"
exec "$SRC_DIR/install.sh" "$@"
