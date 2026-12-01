# Changelog

## v0.1.0 - 2026-12-01

Rilis pertama.

- Installer WineHQ Stable untuk Ubuntu 24.04 dengan Wine prefix terisolasi khusus StarDesk
- Perintah tunggal `stardesk-ubuntu` dengan subcommand `install`, `run`, `doctor`, `uninstall`, dan `version`
- Cara install mudah: one-liner `bootstrap.sh`, paket `.deb`, `make install`, atau clone manual
- Skrip diagnosa `doctor.sh` dan uninstaller yang aman (Wine tidak ikut terhapus)
- Dokumentasi Wayland vs Xorg, troubleshooting, dan checklist QA
- CI untuk ShellCheck dan smoke test, plus workflow release yang membangun `.deb` dan `.tar.gz` otomatis dari tag

Batasan: StarDesk tidak mendukung Linux secara resmi. Keberhasilan install, login, dan koneksi
di Wine harus dibuktikan per mesin dengan checklist QA.
