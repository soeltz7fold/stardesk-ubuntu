# stardesk-ubuntu

Menjalankan aplikasi resmi **StarDesk (Windows)** di **Ubuntu 24.04 LTS** dengan Wine.

> Status: eksperimental (v0.1). Ini bukan produk resmi StarDesk dan tidak berafiliasi dengan StarDesk / GearUP.
> StarDesk saat ini hanya mendukung Windows dan Mac sebagai host. Linux tidak didukung secara resmi,
> jadi hasil di Wine bisa berbeda dan beberapa fitur mungkin tidak bekerja.

## Kenapa repo ini ada

- StarDesk tidak menyediakan installer native Linux.
- Repo ini menyediakan installer yang rapi, bisa diulang (idempotent), bisa didiagnosis, dan bisa di-uninstall,
  bukan sekadar catatan perintah acak.

## Persyaratan

- Ubuntu 24.04 LTS (Noble), arsitektur x86_64
- Koneksi internet (sekitar 100 MB untuk StarDesk, plus paket Wine) dan hak `sudo`
- Disarankan memakai sesi Xorg / XWayland untuk percobaan pertama. Lihat `docs/wayland.md`.

## Cara install (pilih salah satu)

Tidak perlu mengunduh apa pun secara manual. Wine, semua kebutuhan, dan
StarDesk resmi diunduh dan dipasang otomatis dalam **satu kali install**.

### Cara 1: Satu baris (paling enak)

```bash
curl -fsSL https://raw.githubusercontent.com/soeltz7fold/stardesk-ubuntu/main/bootstrap.sh | bash
```

### Cara 2: Paket .deb dari halaman Releases

```bash
# Unduh stardesk-ubuntu_0.2.0_all.deb dari https://github.com/soeltz7fold/stardesk-ubuntu/releases
sudo apt install ./stardesk-ubuntu_0.2.0_all.deb
stardesk-ubuntu install
stardesk-ubuntu run
```

### Cara 3: Clone manual

```bash
git clone https://github.com/soeltz7fold/stardesk-ubuntu.git
cd stardesk-ubuntu
./install.sh
./run.sh
```

Catatan: StarDesk diunduh dari endpoint resmi StarDesk dan dipasang secara
senyap. Jika mode senyap gagal di mesinmu, installer otomatis membuka wizard
biasa. File installer lokal tetap bisa dipakai dengan
`stardesk-ubuntu install --installer /path/file.exe`.

Setelah terinstall, StarDesk bisa dibuka dari menu aplikasi **StarDesk (Wine)**
atau dari **shortcut di Desktop** yang bisa diklik dua kali, lengkap dengan ikon.
Launcher bisa dibuat atau diperbarui kapan pun tanpa install ulang:

```bash
stardesk-ubuntu shortcut
```

Perintah `stardesk-ubuntu` punya subcommand `install`, `run`, `doctor`, `verify`, `shortcut`, `uninstall`, dan `version`.

## Memastikan bisa langsung dipakai

Install belum dianggap selesai sebelum terbukti bisa dipakai. `install.sh`
menjalankan verifikasi otomatis di akhir, dan verifikasi yang sama bisa
dijalankan kapan pun:

```bash
stardesk-ubuntu verify
```

Verify memeriksa Wine, prefix, file aplikasi, lalu **menjalankan StarDesk
sungguhan selama 15 detik**. Hasilnya tegas: `SIAP PAKAI` atau
`BELUM SIAP PAKAI` beserta langkah yang gagal. Bukti terakhir tetap di tangan
pengguna: login ke akun StarDesk dan coba remote ke perangkat lain satu kali.
Hapus instalasi dengan `stardesk-ubuntu uninstall`. Wine tidak ikut terhapus secara default.

## Yang dilakukan install.sh

1. Memeriksa versi Ubuntu, arsitektur, dan sesi grafis.
2. Mengunduh installer StarDesk dari endpoint resmi StarDesk, lalu memvalidasinya sebagai executable Windows asli.
3. Mengaktifkan arsitektur `i386`.
4. Menambahkan repository resmi WineHQ untuk Ubuntu 24.04 (`noble`).
5. Menginstall `winehq-stable`, Winetricks, dan alat pendukung.
6. Membuat Wine prefix khusus di `~/.local/share/stardesk-ubuntu/wineprefix`, terpisah dari aplikasi Wine lain.
7. Memasang StarDesk secara senyap di prefix tersebut, dengan fallback wizard jika mode senyap gagal.
8. Membuat launcher `StarDesk (Wine)` di menu aplikasi.

File StarDesk tidak disimpan di repo ini karena alasan lisensi. Installer mengunduhnya langsung dari endpoint resmi StarDesk saat proses install, memvalidasinya, dan menyimpannya sebagai cache lokal.

## Dokumentasi

- `PLAN.md` - rencana produk, scope, risiko, dan roadmap
- `docs/development-status.md` - status pengembangan terkini: yang sudah terbukti, perjalanan debugging, batasan, dan TODO ke depan
- `docs/wayland.md` - catatan Wayland, XWayland, dan Xorg
- `docs/troubleshooting.md` - masalah umum dan cara mengatasinya
- `docs/qa-checklist.md` - checklist pengujian manual di mesin / VM bersih

## Pengujian

```bash
./tests/smoke.sh
```

CI di GitHub Actions menjalankan ShellCheck dan smoke test di `ubuntu-24.04`.

## Batasan yang diketahui

- Belum terbukti di semua hardware. Status keberhasilan install, login, dan koneksi remote harus dicatat di issue dengan hasil `./doctor.sh`.
- Fitur yang bergantung pada driver Windows, service Windows, atau anti-cheat kemungkinan tidak bekerja di Wine.
- Performa tinggi seperti 4K / 144 FPS dan Wake-on-LAN tidak dijanjikan.
- Jika StarDesk memeriksa lingkungan Wine dan menolak berjalan, repo ini tidak akan menembus pemeriksaan tersebut.
  Alternatifnya adalah VM Windows atau menunggu dukungan Linux resmi.

## Lisensi

Skrip dan dokumentasi di repo ini memakai lisensi MIT. StarDesk sendiri tunduk pada lisensi StarDesk.
