#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Memeriksa sintaks Bash..."
for script in install.sh run.sh doctor.sh uninstall.sh launcher.sh verify.sh clean-uninstall.sh bootstrap.sh stardesk-ubuntu packaging/build-deb.sh; do
  bash -n "$script"
  echo "  OK: $script"
done

echo "Memeriksa --help (tidak boleh mengubah sistem)..."
./install.sh --help >/dev/null
./run.sh --help >/dev/null
./doctor.sh --help >/dev/null
./uninstall.sh --help >/dev/null
./bootstrap.sh --help >/dev/null
./launcher.sh --help >/dev/null
./verify.sh --help >/dev/null
./clean-uninstall.sh --help >/dev/null
./stardesk-ubuntu help >/dev/null
echo "  OK: semua --help"

echo "Memeriksa winemenubuilder dimatikan..."
grep -q "winemenubuilder.exe=d" run.sh
grep -q "winemenubuilder.exe=d" install.sh
grep -q "winemenubuilder.exe=d" verify.sh
echo "  OK: winemenubuilder nonaktif di run, install, dan verify"

echo "Memeriksa launcher membuat shortcut yang benar..."
LAUNCH_HOME="$(mktemp -d)"
mkdir -p "$LAUNCH_HOME/.local/share/applications/wine/Programs"
touch "$LAUNCH_HOME/.local/share/applications/wine/Programs/StarDesk.desktop"
HOME="$LAUNCH_HOME" XDG_DATA_HOME="$LAUNCH_HOME/.local/share" ./launcher.sh >/dev/null
test ! -e "$LAUNCH_HOME/.local/share/applications/wine/Programs/StarDesk.desktop"
test -f "$LAUNCH_HOME/.local/share/applications/stardesk-ubuntu.desktop"
test -f "$LAUNCH_HOME/Desktop/StarDesk (Wine).desktop"
test -x "$LAUNCH_HOME/Desktop/StarDesk (Wine).desktop"
test -f "$LAUNCH_HOME/.local/share/icons/hicolor/scalable/apps/stardesk-ubuntu.svg"
grep -q "^Exec=.* run$" "$LAUNCH_HOME/.local/share/applications/stardesk-ubuntu.desktop"
grep -q "^Icon=stardesk-ubuntu$" "$LAUNCH_HOME/.local/share/applications/stardesk-ubuntu.desktop"
HOME="$LAUNCH_HOME" XDG_DATA_HOME="$LAUNCH_HOME/.local/share" ./stardesk-ubuntu shortcut >/dev/null
HOME="$LAUNCH_HOME" XDG_DATA_HOME="$LAUNCH_HOME/.local/share" ./doctor.sh > "$LAUNCH_HOME/doctor.txt"
grep -q "Menu aplikasi: ada" "$LAUNCH_HOME/doctor.txt"
rm -rf "$LAUNCH_HOME"
echo "  OK: launcher menu, shortcut Desktop, ikon, dan doctor"

echo "Memeriksa auto-download StarDesk..."
./install.sh --help | grep -q "api.stardesk.net" || { echo "  GAGAL: URL unduhan resmi tidak ada di --help" >&2; exit 1; }
FAKE_HOME="$(mktemp -d)"
if HOME="$FAKE_HOME" XDG_DATA_HOME="$FAKE_HOME/.local/share" ./install.sh --no-download >/dev/null 2>&1; then
  echo "  GAGAL: --no-download tanpa installer lokal harus exit non-zero" >&2
  rm -rf "$FAKE_HOME"
  exit 1
fi
rm -rf "$FAKE_HOME"
echo "  OK: URL resmi tercantum dan --no-download gagal dengan benar tanpa file lokal"

echo "Memeriksa verify menolak keadaan belum terpasang..."
VERIFY_HOME="$(mktemp -d)"
if HOME="$VERIFY_HOME" XDG_DATA_HOME="$VERIFY_HOME/.local/share" ./verify.sh --no-launch >/dev/null 2>&1; then
  echo "  GAGAL: verify harus exit non-zero saat StarDesk belum terpasang" >&2
  rm -rf "$VERIFY_HOME"
  exit 1
fi
rm -rf "$VERIFY_HOME"
echo "  OK: verify gagal dengan benar pada sistem kosong"

echo "Memeriksa run.sh menulis log saat gagal..."
RUN_HOME="$(mktemp -d)"
if HOME="$RUN_HOME" XDG_DATA_HOME="$RUN_HOME/.local/share" ./run.sh >/dev/null 2>&1; then
  echo "  GAGAL: run.sh harus exit non-zero sebelum StarDesk terpasang" >&2
  rm -rf "$RUN_HOME"
  exit 1
fi
test -s "$RUN_HOME/.local/share/stardesk-ubuntu/logs/run.log"
grep -q "ERROR" "$RUN_HOME/.local/share/stardesk-ubuntu/logs/run.log"
HOME="$RUN_HOME" XDG_DATA_HOME="$RUN_HOME/.local/share" ./stardesk-ubuntu log > "$RUN_HOME/log-out.txt"
grep -q "ERROR" "$RUN_HOME/log-out.txt"
rm -rf "$RUN_HOME"
echo "  OK: kegagalan tercatat di log dan bisa dibaca lewat stardesk-ubuntu log"

echo "Memeriksa clean-uninstall menghapus bersih di HOME palsu..."
CLEAN_HOME="$(mktemp -d)"
mkdir -p "$CLEAN_HOME/.local/share/applications/wine/Programs" \
         "$CLEAN_HOME/.local/share/icons/hicolor/scalable/apps" \
         "$CLEAN_HOME/.local/share/stardesk-ubuntu/wineprefix" \
         "$CLEAN_HOME/.local/opt/stardesk-ubuntu" \
         "$CLEAN_HOME/.local/bin" "$CLEAN_HOME/Desktop"
touch "$CLEAN_HOME/.local/share/applications/stardesk-ubuntu.desktop" \
      "$CLEAN_HOME/.local/share/applications/wine/Programs/StarDesk.desktop" \
      "$CLEAN_HOME/.local/share/icons/hicolor/scalable/apps/stardesk-ubuntu.svg" \
      "$CLEAN_HOME/.local/share/stardesk-ubuntu/wineprefix/marker" \
      "$CLEAN_HOME/.local/bin/stardesk-ubuntu" \
      "$CLEAN_HOME/Desktop/StarDesk (Wine).desktop"
HOME="$CLEAN_HOME" XDG_DATA_HOME="$CLEAN_HOME/.local/share" ./clean-uninstall.sh --yes >/dev/null
test ! -e "$CLEAN_HOME/.local/share/applications/stardesk-ubuntu.desktop"
test ! -e "$CLEAN_HOME/.local/share/applications/wine/Programs/StarDesk.desktop"
test ! -e "$CLEAN_HOME/.local/share/icons/hicolor/scalable/apps/stardesk-ubuntu.svg"
test ! -e "$CLEAN_HOME/.local/share/stardesk-ubuntu"
test ! -e "$CLEAN_HOME/.local/opt/stardesk-ubuntu"
test ! -e "$CLEAN_HOME/.local/bin/stardesk-ubuntu"
test ! -e "$CLEAN_HOME/Desktop/StarDesk (Wine).desktop"
rm -rf "$CLEAN_HOME"
echo "  OK: semua sisa terhapus bersih"

echo "Memeriksa kriteria hidup verify memakai service StarDesk..."
grep -q "StarDeskService" verify.sh
grep -q "StarDeskService" run.sh
echo "  OK: verify dan run mengenali service sebagai tanda hidup"

echo "Memeriksa StarDeskServer dihidupkan oleh run dan verify..."
grep -q "StarDeskServer" run.sh
grep -q "StarDeskServer" verify.sh
grep -q "ensure_server" run.sh
echo "  OK: run.sh dan verify.sh menyalakan StarDeskServer (kunci melewati splash)"

echo "Memeriksa pemilihan exe utama (bukan program pembantu)..."
EXE_HOME="$(mktemp -d)"
BIN_DIR="$EXE_HOME/.local/share/stardesk-ubuntu/wineprefix/drive_c/Program Files/StarDesk/bin"
ROOT_DIR="$EXE_HOME/.local/share/stardesk-ubuntu/wineprefix/drive_c/Program Files/StarDesk"
mkdir -p "$BIN_DIR"
touch "$BIN_DIR/stardesk-mux.exe" "$BIN_DIR/StarDeskService.exe" "$BIN_DIR/StarDeskServer.exe" \
      "$BIN_DIR/StarDeskHealthd.exe" "$BIN_DIR/Upgrade.exe" "$BIN_DIR/Uninstall.exe" \
      "$BIN_DIR/StarDesk.exe" "$ROOT_DIR/StarDesk.exe"
HOME="$EXE_HOME" XDG_DATA_HOME="$EXE_HOME/.local/share" ./verify.sh --no-launch > "$EXE_HOME/verify-out.txt" 2>&1 || true
grep -q "Program Files/StarDesk/StarDesk.exe" "$EXE_HOME/verify-out.txt"
if grep -q "ditemukan: .*mux" "$EXE_HOME/verify-out.txt"; then
  echo "  GAGAL: yang dipilih masih program pembantu mux" >&2
  rm -rf "$EXE_HOME"
  exit 1
fi
rm -rf "$EXE_HOME"
echo "  OK: exe pintu masuk StarDesk/StarDesk.exe yang dipilih"

echo "Memeriksa CLI..."
test "$(./stardesk-ubuntu version)" = "$(tr -d '[:space:]' < VERSION)"
./stardesk-ubuntu doctor >/dev/null
if ./stardesk-ubuntu perintah-ngawur >/dev/null 2>&1; then
  echo "  GAGAL: perintah tidak dikenal harus exit non-zero" >&2
  exit 1
fi
echo "  OK: CLI version, doctor, dan perintah tidak dikenal"

echo "Memeriksa doctor.sh berjalan tanpa mengubah sistem..."
./doctor.sh >/dev/null
echo "  OK: doctor.sh"

if command -v shellcheck >/dev/null 2>&1; then
  echo "Menjalankan ShellCheck..."
  shellcheck install.sh run.sh doctor.sh uninstall.sh launcher.sh verify.sh clean-uninstall.sh bootstrap.sh stardesk-ubuntu packaging/build-deb.sh tests/smoke.sh
  echo "  OK: shellcheck"
else
  echo "ShellCheck tidak terpasang, dilewati."
fi

echo "Smoke test selesai."
