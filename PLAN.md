# Plan: StarDesk di Ubuntu 24.04 lewat Wine

## 1. Sudut pandang Product Manager

### Masalah
Pengguna Ubuntu 24.04 ingin memakai StarDesk, tetapi StarDesk hanya menyediakan host Windows dan macOS.
Tidak ada jalur Linux resmi.

### Pengguna utama
- Pengguna Ubuntu yang perlu mengendalikan StarDesk dari Ubuntu, atau bereksperimen menjadikannya host.
- Pengguna teknis yang nyaman memakai terminal dasar.

### Tujuan v0.1
Satu perintah install yang bisa diulang, satu perintah run, satu perintah diagnosa, dan satu perintah uninstall.

### Scope v0.1
- Installer WineHQ Stable untuk Ubuntu 24.04 (noble)
- Wine prefix terisolasi khusus StarDesk
- Launcher desktop
- Skrip diagnosa dan uninstall yang aman
- Dokumentasi batasan, Wayland, dan troubleshooting
- CI untuk ShellCheck dan smoke test

### Non-goals v0.1
- Membundel atau mendistribusikan file StarDesk
- Menjamin fitur 4K / 144 FPS, Wake-on-LAN, atau fitur berbasis driver Windows
- Menembus pemeriksaan anti-Wine atau anti-cheat
- Dukungan distro selain Ubuntu 24.04

### Ukuran sukses
- Install berhasil di VM Ubuntu 24.04 bersih mengikuti README tanpa langkah tambahan.
- Hasil uji (install, buka aplikasi, login, koneksi) dicatat jujur di checklist QA, termasuk yang gagal.

## 2. Sudut pandang Programmer

### Teknologi
- Bash dengan `set -euo pipefail`, tanpa runtime tambahan
- WineHQ Stable dari repository resmi WineHQ untuk noble
- Winetricks bila nanti ada dependensi Windows yang terbukti dibutuhkan
- Prefix terisolasi di `~/.local/share/stardesk-ubuntu/wineprefix`
- GitHub Actions di `ubuntu-24.04` untuk ShellCheck dan smoke test

### Prinsip
- Idempotent: install ulang tidak merusak instalasi yang ada.
- Aman secara default: uninstall tidak menghapus Wine dan tidak menghapus prefix tanpa flag eksplisit.
- Tidak menebak URL unduhan `.exe`. Halaman unduhan resmi tidak mengekspos URL file langsung secara stabil,
  jadi pengguna mengunduh sendiri dan installer memvalidasi file yang diberikan.
- Diagnosa dulu: `doctor.sh` mengumpulkan fakta sebelum perubahan dilakukan.

## 3. Sudut pandang QA

### Risiko terbesar
1. Sesi Wayland bawaan Ubuntu 24.04 mengganggu screen capture dan input.
2. Installer StarDesk bergantung pada service atau driver Windows yang tidak ada di Wine.
3. Login Google atau komponen web di dalam aplikasi tidak bekerja di Wine.
4. Audio, Vulkan, dan multi-monitor berperilaku berbeda antar hardware.

### Strategi uji
- Smoke test otomatis untuk sintaks dan `--help`.
- Checklist manual di VM bersih untuk install, run, login, koneksi, upgrade, dan uninstall.
- Setiap laporan bug wajib menyertakan keluaran `doctor.sh`.

## Roadmap

- v0.1: installer, launcher, doctor, uninstall, dokumentasi, CI
- v0.2: hasil uji VM bersih, perbaikan dependensi Winetricks bila terbukti perlu
- v0.3: profil Bottles sebagai alternatif GUI
- v1.0: hanya jika install, login, dan koneksi terbukti stabil di beberapa mesin
