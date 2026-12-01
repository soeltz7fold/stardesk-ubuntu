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
- Koneksi internet dan hak `sudo`
- File installer StarDesk untuk Windows (`.exe`) yang diunduh sendiri dari halaman resmi:
  https://www.stardesk.net/download/
- Disarankan memakai sesi Xorg / XWayland untuk percobaan pertama. Lihat `docs/wayland.md`.

## Cara install (pilih salah satu)

Unduh dulu installer StarDesk untuk Windows dari https://www.stardesk.net/download/
Nama file `.exe` bisa berbeda tergantung versi, sesuaikan path-nya.

### Cara 1: Satu baris (paling enak)

```bash
curl -fsSL https://raw.githubusercontent.com/soeltz7fold/stardesk-ubuntu/main/bootstrap.sh | bash -s -- --installer "$HOME/Downloads/StarDesk.exe"
```

### Cara 2: Paket .deb dari halaman Releases

```bash
# Unduh stardesk-ubuntu_0.1.0_all.deb dari https://github.com/soeltz7fold/stardesk-ubuntu/releases
sudo apt install ./stardesk-ubuntu_0.1.0_all.deb

stardesk-ubuntu doctor
stardesk-ubuntu install --installer "$HOME/Downloads/StarDesk.exe"
stardesk-ubuntu run
```

### Cara 3: Clone manual

```bash
git clone https://github.com/soeltz7fold/stardesk-ubuntu.git
cd stardesk-ubuntu
./doctor.sh
./install.sh --installer "$HOME/Downloads/StarDesk.exe"
./run.sh
```

Setelah terinstall, StarDesk juga bisa dibuka dari menu aplikasi: **StarDesk (Wine)**.

Perintah `stardesk-ubuntu` punya subcommand `install`, `run`, `doctor`, `uninstall`, dan `version`.
Hapus instalasi dengan `stardesk-ubuntu uninstall`. Wine tidak ikut terhapus secara default.

## Yang dilakukan install.sh

1. Memeriksa versi Ubuntu, arsitektur, dan sesi grafis.
2. Mengaktifkan arsitektur `i386`.
3. Menambahkan repository resmi WineHQ untuk Ubuntu 24.04 (`noble`).
4. Menginstall `winehq-stable`, Winetricks, dan alat pendukung.
5. Membuat Wine prefix khusus di `~/.local/share/stardesk-ubuntu/wineprefix`, terpisah dari aplikasi Wine lain.
6. Menjalankan installer StarDesk di prefix tersebut. Ikuti wizard instalasinya seperti di Windows.
7. Membuat launcher `StarDesk (Wine)` di menu aplikasi.

File StarDesk tidak disimpan di repo ini karena alasan lisensi. Installer hanya memakai file yang kamu unduh sendiri.

## Dokumentasi

- `PLAN.md` - rencana produk, scope, risiko, dan roadmap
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
