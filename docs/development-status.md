# Status Pengembangan stardesk-ubuntu

_Diperbarui terakhir: 2 Desember 2026, 02:00 WIB — versi rilis terakhir: **v0.10.1**_

Dokumen ini merangkum apa yang sudah dibangun, apa yang sudah terbukti di
mesin nyata, bagaimana masalah tersulitnya dipecahkan, dan apa langkah
berikutnya. Pelengkap dari `PLAN.md` (rencana awal) dan `CHANGELOG.md`
(catatan rilis per versi).

## Ringkasan proyek

StarDesk (aplikasi remote desktop) hanya menyediakan host untuk Windows dan
Mac; tidak ada installer Linux resmi. Proyek ini menempuh **Jalur A**:
menjalankan StarDesk resmi (Windows) di Ubuntu 24.04 LTS lewat Wine, dengan
pengalaman yang dituntut sejak awal:

- Satu kali install yang mengunduh otomatis StarDesk dan semua kebutuhannya
- Launcher/shortcut Ubuntu yang bisa diklik seperti aplikasi biasa
- Bukti yang bisa diverifikasi, bukan sekadar klaim "terpasang"

Target: Ubuntu 24.04 LTS (Noble), x86_64, sesi X11 (Wayland belum teruji).

## Status terbukti saat ini

Di mesin pengguna (Ubuntu 24.04.5, GNOME X11, WineHQ 11.0), per 2 Des 2026:

| Tahap | Status | Bukti |
| --- | --- | --- |
| Install satu kali (Wine + StarDesk otomatis) | ✅ Terbukti | Log install penuh, unduhan 102 MB tervalidasi |
| Launcher Ubuntu (menu aplikasi + shortcut Desktop) | ✅ Terbukti | Shortcut tampil dan bisa diklik |
| `stardesk-ubuntu verify` | ✅ SIAP PAKAI | Output verify v0.8.0, 02 Des 00:16 WIB |
| Menu utama StarDesk tampil dari satu klik | ✅ Terbukti | Screenshot 02 Des 01:24 dan 01:31 WIB |
| Login akun Google | ✅ Terbukti | Dilaporkan pengguna 02 Des 01:40 WIB |
| Sesi remote nyata (client maupun host) | ⏳ Belum diuji | Lihat TODO |

## Yang sudah dibangun

- `install.sh` — install satu kali: memasang WineHQ Stable dari repo resmi
  WineHQ, membuat prefix terisolasi di
  `~/.local/share/stardesk-ubuntu/wineprefix`, mengunduh StarDesk dari
  endpoint resmi (`api.stardesk.net`), memvalidasi (ukuran + header PE),
  memasang senyap (NSIS `/S` dengan fallback wizard), membuat launcher,
  lalu memverifikasi otomatis di akhir.
- CLI `stardesk-ubuntu` — subcommand `install`, `run`, `doctor`, `verify`,
  `log`, `shortcut`, `uninstall`, `clean-uninstall`, `version`, `help`.
- `bootstrap.sh` — pintu masuk satu baris (curl) yang meng-clone repo dan
  meneruskan argumen ke `install.sh`.
- `launcher.sh` — ikon SVG sendiri, entri menu aplikasi, shortcut Desktop
  yang bisa diklik, aksi klik-kanan Doctor dan Lihat Log, plus pembersihan
  entri menu sampah buatan Wine.
- `verify.sh` — pemeriksaan Wine, prefix, exe, dan uji nyala dengan
  kriteria hidup yang benar (lihat perjalanan debugging di bawah).
- `run.sh` — pencatatan lengkap ke `logs/run.log` (rotasi 5 MB), dialog
  error zenity bila gagal, dan — sejak v0.9.0 — menyalakan
  `StarDeskServer.exe` sebelum client.
- `clean-uninstall.sh` — hapus bersih level pengguna yang tidak bisa
  dilakukan `apt remove/purge` (launcher, ikon, prefix, cache unduhan,
  log), dengan pembangunan ulang database aplikasi dan cache ikon GNOME.
  Wine sendiri tidak pernah ikut dihapus.
- Kemasan `.deb` (`dpkg-deb`) dan tarball lewat `Makefile`; update cukup
  dengan `sudo apt install ./file.deb` baru (tidak ada repo apt/PPA).
- CI GitHub Actions (ShellCheck + smoke test) dan workflow Release yang
  menerbitkan `.deb` + `.tar.gz` di setiap tag `v*`.
- Smoke test mencakup, antara lain: semua skrip lolos `bash -n`, launcher
  di HOME palsu, penolakan verify di sistem kosong, pemilihan exe yang
  benar di antara exe pembantu palsu, logging kegagalan run,
  `clean-uninstall` di HOME palsu, dan keberadaan mekanisme
  StarDeskServer di run/verify.

## Kronologi versi

| Versi | Isi pokok |
| --- | --- |
| v0.1.0 | Rangka awal: CLI, bootstrap, Makefile, .deb |
| v0.2.0 | Install satu kali dengan unduh otomatis StarDesk |
| v0.3.0 | Launcher Ubuntu: ikon, menu aplikasi, shortcut Desktop |
| v0.4.0 | `verify.sh` + uji nyala otomatis (**rusak**, digantikan v0.4.1) |
| v0.4.1 | Perbaikan darurat verify |
| v0.4.2 | winemenubuilder dimatikan; shortcut membersihkan entri Wine |
| v0.5.0 | Logging run, perintah `log`, dialog error zenity |
| v0.6.0 | `clean-uninstall.sh` |
| v0.7.0 | Pemilihan exe ditulis ulang (prioritas `bin/StarDesk.exe`) |
| v0.7.1 | Prioritas exe dibalik: root `StarDesk.exe` lebih dulu |
| v0.8.0 | Kriteria hidup verify diperbaiki: service/proses/jendela |
| v0.9.0 | `ensure_server`: StarDeskServer dinyalakan sebelum client |
| v0.10.0 | Cek WebView2 di verify/doctor + perintah perbaikan `fix-webview2` |
| v0.10.1 | Ikon ganda di Desktop: shortcut Windows `StarDesk.lnk` dari installer dibersihkan launcher dan run |

## Perjalanan debugging: splash yang tidak pernah selesai

Masalah tersulit proyek ini: StarDesk terpasang dan menyala, tetapi tidak
pernah melewati splash. Gejalanya konsisten — splash tampil, CPU ±0%,
tidak ada error, tidak ada crash — lalu aplikasi keluar diam-diam atau
menunggu selamanya. Proses penyelesaiannya:

### Vonis-vonis awal yang ternyata keliru

1. **"Aplikasi mati sebelum 15 detik"** — verify menuntut proses
   `StarDesk.exe` tetap hidup, padahal exe itu adalah *launcher* yang
   memang keluar setelah menyalakan `StarDeskService.exe`. Diperbaiki di
   v0.8.0: tanda hidup adalah service/proses StarDesk lain atau
   jendelanya.
2. **"Prefix hilang sendiri"** — ternyata pengguna sendiri menjalankan
   `rm -rf` prefix (instruksi lama) dan `stardesk-ubuntu clean-uninstall`
   di sela percobaan; keduanya memang menghapus data secara desain.
   Terlihat jelas dari `history` shell.
3. **Pemilihan exe** — finder awal mengambil `bin/stardesk-mux.exe`
   (program pembantu yang mencetak versi lalu keluar). Sempat dikira
   `bin/StarDesk.exe` adalah GUI utama (v0.7.0); bukti log menunjukkan
   dia keluar dalam 0 detik berkode 255 saat dijalankan langsung,
   sedangkan root `StarDesk.exe` menampilkan splash. Prioritas dibalik
   di v0.7.1 dan target shortcut resmi Windows
   (`C:\Program Files\StarDesk\StarDesk.exe`) mengonfirmasinya.

### Hipotesis yang diuji dan gugur

- **Folder `C:\ProgramData\StarDesk` hilang** — di install awal memang
  tidak ada; di install berikutnya dibuat installer dan hanya berisi
  `config.ini` dengan `uuid`. Skrip `stardesk_channel_config.ps1` dari
  installer resmi berhasil diekstrak dan dibaca tuntas: isinya hanya
  atribusi marketing (channel/UTM), jadi config minimal itu **normal**
  dan bukan penyebab.
- **WebView2 hilang** — benar tidak terpasang (installer StarDesk gagal
  memasangnya di Wine; paketnya memang membawa `WebView2Loader.dll`).
  Runtime standalone x64 resmi (v158.0.4370.45) dipasang manual ke
  prefix. Perlu, tetapi **bukan** kunci splash: setelah terpasang pun
  client tetap menunggu dan proses `msedgewebview2.exe` tidak pernah
  muncul.
- **Direktori kerja (CWD)** — menjalankan dari folder install maupun
  dari folder `bin` tidak mengubah hasil.
- **Desktop virtual Wine** — splash tampil sama saja (dengan artefak
  bingkai hitam), bukan obatnya.
- **Lock basi / crash tersembunyi** — tidak ada file lock; session.json
  Sentry client dan service berstatus `ok`, errors 0, tidak ada
  minidump. Client keluar secara sadar setelah menunggu.
- **Menunggu jaringan** — tidak ada koneksi `SYN-SENT` menggantung;
  proses client (`source=start.exe` di daftar proses Linux — nama
  samaran yang membuatnya lolos dari `pgrep stardesk`) berstatus
  sleeping, 24 thread, 6 socket.

### Akar masalah sebenarnya

Client menunggu **`StarDeskServer.exe`** — komponen server/streamer yang
di Windows dihidupkan oleh `StarDeskService`. Di Wine, service tidak
pernah bisa menghidupkannya: fungsi sesi Windows yang dipakai untuk
melahirkan proses ke sesi user hanya semi-stub di Wine
(`WTSGetActiveConsoleSessionId` stub, `WTSQueryUserToken` semi-stub,
spam `WTSEnumerateSessionsW` di log). Akibatnya server tidak pernah
jalan dan client menunggu selamanya di splash.

Begitu `bin\StarDeskServer.exe` dijalankan manual dari terminal
(2 Des 2026, 01:24 WIB), menu utama StarDesk langsung tampil penuh:
Remote Access, Get Started, login Google/Email. Perbaikannya dibakukan
di **v0.9.0**: `run.sh` menjalankan StarDeskServer lebih dulu bila belum
jalan (`ensure_server`), dan `verify.sh` menirunya sebelum uji nyala.
Terbukti ulang lewat launcher biasa: menu muncul sendiri tanpa terminal
kedua.

## Batasan yang diketahui

- Dialog crash `devnode.exe` muncul tiap start. Itu pembantu USB
  redirection (`bin\client\devnode.exe`) yang berurusan dengan driver
  perangkat Windows — tidak bisa jalan di Wine. Tidak fatal; klik Close.
  Fitur yang terdampak hanya USB redirection.
- Driver StarDesk (display virtual `SDIddDriver`, USB) tidak bisa
  terpasang di Wine. Konsekuensi yang harus diantisipasi: peran sebagai
  **host** (perangkat lain me-remote masuk ke Ubuntu ini) berisiko
  terbatas; peran sebagai **client** tidak bergantung pada driver itu.
- Error service Wine (`RpcSs`, `nsiproxy`, `NDIS`, `winebus`, dll.)
  muncul berulang di mesin pengujian tetapi tidak menghentikan
  aplikasi. Penyebab dasarnya di mesin itu belum diidentifikasi.
- Ini jalur tidak resmi: StarDesk tidak mendukung Linux. Pembaruan
  StarDesk di masa depan bisa mengubah perilaku yang ditemukan di sini
  (nama proses, rantai service/server, kebutuhan WebView2).
- `.deb` belum pernah diperiksa dengan lintian.
- Baru terbukti di satu mesin dan sesi X11. Wayland murni belum teruji
  (lihat `docs/wayland.md`).

## TODO ke depan

### Prioritas 1 — bukti fungsi

- [ ] Tes sesi remote arah **client**: dari Ubuntu ini me-remote
  perangkat lain yang login akun StarDesk yang sama (layar tampil,
  mouse/keyboard berfungsi, clipboard, audio bila ada).
- [ ] Tes arah **host**: perangkat lain me-remote masuk ke Ubuntu ini;
  dokumentasikan hasilnya apa adanya, termasuk bila gagal karena driver
  display virtual.
- [ ] Isi matriks hasil tes ke `docs/qa-checklist.md` dan perbarui tabel
  status di dokumen ini.

### Prioritas 2 — polesan rilis v0.9.1

- [ ] Bungkam dialog crash proses pembantu (registry Wine
  `HKCU\Software\Wine\WineDbg`, `ShowCrashDialog=0`) — timbang dampaknya
  terhadap visibilitas crash aplikasi utama; log tetap harus tercatat.
- [x] Pemeriksaan WebView2 di `verify` dan `doctor` (hadir/hilang + versi,
  dibandingkan dengan versi terbukti baik 158.0.4370.45) dan perbaikan satu
  perintah `stardesk-ubuntu fix-webview2` dengan persetujuan eksplisit —
  selesai di v0.10.0.
- [ ] `install.sh`: pasang WebView2 Runtime otomatis bila belum ada di
  prefix (unduh installer standalone resmi Microsoft, verifikasi
  ukuran/tanda tangan file), supaya tidak ada lagi langkah manual.
- [ ] `run.sh`: bila StarDeskServer mati di tengah sesi, tawarkan/
  lakukan penyalaan ulang dan catat jelas di log.

### Prioritas 3 — ketahanan dan jangkauan

- [ ] Uji di mesin Ubuntu 24.04 kedua dan di sesi Wayland/XWayland.
- [ ] Jalankan lintian pada `.deb`; perbaiki temuan yang relevan.
- [ ] Pertimbangkan repo apt/PPA agar update tidak perlu mengunduh
  `.deb` manual.
- [ ] Uji regresi setiap ada pembaruan StarDesk (versi installer baru):
  endpoint unduhan, nama exe, rantai service/server, kebutuhan WebView2.
- [ ] Selidiki akar error service Wine di mesin pengujian (kandidat:
  sisa wineserver dari era Wine 9, kernel kustom) — bila ketemu,
  dokumentasikan di `docs/troubleshooting.md`.

### Ditunda

- Tailscale untuk akses terminal jarak jauh ke mesin pengguna —
  ditunda atas permintaan pengguna sejak 1 Des 2026; tautan persetujuan
  dan kunci publik sudah disiapkan bila ingin dilanjutkan.
