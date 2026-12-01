# Troubleshooting

Selalu mulai dari:

```bash
./doctor.sh
```

Lampirkan keluarannya saat membuka issue. Jangan menebak tanpa data diagnosa.

## Wine belum terpasang atau versi lama

Gejala: `wine: command not found` atau versi Wine jauh dari WineHQ Stable.

Periksa:

```bash
wine --version
apt policy winehq-stable
```

Install ulang lewat `./install.sh`. Skrip memakai repository resmi WineHQ untuk Ubuntu 24.04 (`noble`).

## Installer StarDesk tidak ditemukan

Gejala: `Installer StarDesk belum diberikan`.

Unduh file Windows dari https://www.stardesk.net/download/ lalu berikan path-nya secara eksplisit:

```bash
./install.sh --installer "$HOME/Downloads/nama-file.exe"
```

Nama file bisa berbeda antar versi. Repo ini sengaja tidak menebak URL file `.exe`.

## Installer berjalan tetapi StarDesk tidak muncul di prefix

Periksa:

```bash
find "$HOME/.local/share/stardesk-ubuntu/wineprefix" -iname '*stardesk*.exe'
```

Jika kosong, wizard instalasi mungkin gagal di tengah atau memasang ke prefix lain.
Jalankan ulang installer dan catat pesan error Wine yang muncul di terminal.

## Aplikasi terbuka tetapi layar hitam / tidak bisa connect

Urutan cek:

1. Coba sesi Xorg, lihat `docs/wayland.md`.
2. Coba dari jaringan lokal yang sama dengan perangkat pasangan.
3. Catat apakah login berhasil. Jika login gagal, masalahnya berbeda dari masalah koneksi.
4. Buka issue dengan hasil `doctor.sh`, sesi yang dipakai, dan langkah yang sudah dicoba.

## Audio tidak keluar

Periksa server audio di keluaran `doctor.sh` (PipeWire / PulseAudio).
Uji audio aplikasi Windows lain di prefix yang sama untuk membedakan masalah StarDesk dari masalah Wine secara umum.

## Mau mulai dari nol

```bash
./uninstall.sh --purge-prefix --yes
./install.sh --installer "$HOME/Downloads/nama-file.exe"
```

Perintah pertama menghapus prefix StarDesk saja. Wine tidak ikut terhapus.
