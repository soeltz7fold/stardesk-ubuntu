# Checklist QA Manual

Uji di VM atau mesin Ubuntu 24.04 bersih. Tandai setiap baris dengan Lulus, Gagal, atau Tidak Berlaku,
dan simpan catatan versi StarDesk, versi Wine, serta sesi grafis yang dipakai.

## Persiapan

- [ ] Ubuntu 24.04 bersih, sudah `apt update`
- [ ] `./doctor.sh` berjalan dan keluarannya disimpan
- [ ] Installer StarDesk diunduh dari halaman resmi

## Instalasi

- [ ] `./install.sh --installer <file.exe>` selesai tanpa error
- [ ] `wine --version` menunjukkan WineHQ Stable
- [ ] Wizard instalasi StarDesk selesai
- [ ] Launcher `StarDesk (Wine)` muncul di menu aplikasi
- [ ] Menjalankan `./install.sh` kedua kali tidak merusak instalasi (idempotent)

## Fungsi dasar

- [ ] `./run.sh` membuka StarDesk
- [ ] Login berhasil
- [ ] Perangkat pasangan terlihat
- [ ] Koneksi remote tersambung dan layar tampil
- [ ] Input mouse dan keyboard bekerja
- [ ] Audio bekerja, atau kegagalannya tercatat
- [ ] Transfer file bekerja, atau kegagalannya tercatat

## Sesi grafis

- [ ] Diuji di sesi Wayland, hasil dicatat
- [ ] Diuji di sesi Xorg, hasil dicatat

## Uninstall

- [ ] `./uninstall.sh` menghapus launcher dan mempertahankan prefix
- [ ] `./uninstall.sh --purge-prefix` menghapus prefix
- [ ] Wine tetap bisa dipakai aplikasi lain setelah uninstall

## Kasus tepi

- [ ] Install tanpa argumen `--installer` memberi pesan yang jelas, bukan error mentah
- [ ] Install di bukan Ubuntu 24.04 berhenti dengan pesan yang jelas
- [ ] `run.sh` sebelum install memberi pesan yang jelas
- [ ] Disk hampir penuh atau internet putus di tengah install menghasilkan error yang bisa dipahami
