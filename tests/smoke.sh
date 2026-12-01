#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

echo "Memeriksa sintaks Bash..."
for script in install.sh run.sh doctor.sh uninstall.sh; do
  bash -n "$script"
  echo "  OK: $script"
done

echo "Memeriksa --help (tidak boleh mengubah sistem)..."
./install.sh --help >/dev/null
./run.sh --help >/dev/null
./doctor.sh --help >/dev/null
./uninstall.sh --help >/dev/null
echo "  OK: semua --help"

echo "Memeriksa doctor.sh berjalan tanpa mengubah sistem..."
./doctor.sh >/dev/null
echo "  OK: doctor.sh"

if command -v shellcheck >/dev/null 2>&1; then
  echo "Menjalankan ShellCheck..."
  shellcheck install.sh run.sh doctor.sh uninstall.sh tests/smoke.sh
  echo "  OK: shellcheck"
else
  echo "ShellCheck tidak terpasang, dilewati."
fi

echo "Smoke test selesai."
