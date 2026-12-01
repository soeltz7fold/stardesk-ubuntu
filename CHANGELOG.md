# Changelog

## v0.10.1 - 2026-12-02

- Perbaikan ikon ganda di Desktop: installer StarDesk menulis shortcut Windows `StarDesk.lnk` ke folder Desktop Wine yang terpetakan ke Desktop Linux asli, sehingga muncul dua ikon StarDesk. Ikon .lnk itu menjalankan StarDesk tanpa run.sh (tanpa StarDeskServer) dan berhenti di splash. `launcher.sh` kini menghapus .lnk StarDesk dari Desktop saat membuat launcher, dan `run.sh` menghapusnya diam-diam di setiap start agar tidak kembali. `clean-uninstall` ternyata sudah mencakupnya (pola `*stardesk*` di Desktop) dan kini diuji di smoke test

## v0.10.0 - 2026-12-02

- Pemeriksaan WebView2 Runtime di `verify` dan `doctor`: kehadiran dan versi runtime di prefix kini diperiksa sebelum uji nyala, dibandingkan dengan versi yang terbukti baik (158.0.4370.45). Hilang atau usang dilaporkan jelas dalam Bahasa Indonesia
- Perintah baru `stardesk-ubuntu fix-webview2`: perbaikan satu perintah yang mengunduh installer standalone resmi Microsoft (±294 MB) dan memasangnya ke prefix — hanya setelah persetujuan eksplisit pengguna (prompt, atau `--yes`); mode `--check` hanya melaporkan tanpa mengubah apa pun
- `doctor` menawarkan perbaikan langsung (dengan prompt persetujuan) bila runtime hilang/usang; di luar terminal interaktif doctor tetap murni membaca
- Smoke test diperluas: simulasi folder WebView2 hadir (versi terbukti baik terdeteksi LULUS) dan hilang (verify GAGAL dan menawarkan fix-webview2), penolakan perbaikan tanpa persetujuan, dan bukti daftar file prefix tidak berubah oleh pemeriksaan

## v0.9.0 - 2026-12-02

- Perbaikan kunci: menu utama StarDesk akhirnya muncul. Akar masalahnya: client menunggu `StarDeskServer.exe` sebelum melewati splash, tetapi di Wine `StarDeskService` tidak bisa menghidupkan proses server ke sesi user (WTS hanya semi-stub), jadi server tidak pernah jalan dan client menunggu selamanya di splash (CPU ±0%, tanpa error, tanpa crash)
- `run.sh`: kini menjalankan `StarDeskServer.exe` secara manual bila belum jalan, sebelum client dinyalakan (fungsi `ensure_server`)
- `verify.sh`: uji nyala juga menyalakan StarDeskServer lebih dulu, meniru jalur run yang terbukti
- Terbukti di mesin pengguna 2026-12-02 01:24 WIB: begitu StarDeskServer dijalankan manual, menu utama StarDesk (Remote Access, Get Started, login Google/Email) tampil penuh
- Catatan forensik: skrip `stardesk_channel_config.ps1` dari installer resmi sudah dibaca tuntas — isinya hanya atribusi marketing (channel/UTM), jadi config.ini ProgramData yang hanya berisi `uuid` adalah keadaan normal dan BUKAN penyebab splash macet

## v0.8.0 - 2026-12-02

- Tonggak: StarDesk terbukti benar-benar berjalan di Ubuntu 24.04 + Wine 11 pada mesin pengguna (service aktif persisten dan jendela StarDesk terbuka, terverifikasi lewat daftar proses dan `wmctrl -l`)
- Perbaikan kriteria verify: `StarDesk.exe` adalah launcher yang menyalakan `StarDeskService.exe` lalu keluar, jadi tuntutan "proses launcher harus tetap hidup 15 detik" adalah vonis yang salah. Uji nyala sekarang lulus bila service/proses StarDesk lain atau jendelanya terdeteksi hidup, dan langsung lulus bila StarDesk memang sudah berjalan
- `run.sh`: launcher yang keluar dengan kode non-nol tidak lagi dianggap gagal bila StarDesk tetap berjalan

## v0.7.1 - 2026-12-01

- Koreksi prioritas executable berdasarkan bukti di mesin pengguna: `bin/StarDesk.exe` ternyata komponen yang langsung keluar (kode 255, 0 detik) bila dijalankan sendiri, sedangkan `StarDesk.exe` di folder StarDesk adalah pintu masuk yang menampilkan splash startup. Prioritas pemilihan dibalik: root dulu, bin sebagai cadangan

## v0.7.0 - 2026-12-01

- Perbaikan penting: pemilihan executable StarDesk ditulis ulang di `install.sh`, `run.sh`, dan `verify.sh`. Aplikasi utama adalah `StarDesk.exe` di folder `bin` (bersama DLL Qt-nya); versi sebelumnya salah mengambil program pembantu `stardesk-mux.exe` yang memang langsung keluar, sehingga uji nyala gagal dan shortcut seolah tidak membuka
- Program pembantu kini disingkirkan secara eksplisit: mux, mgr, server, service, healthd, launcher, upgrade, uninstall, crashpad, dan utilitas lain

## v0.6.0 - 2026-12-01

- Skrip baru `clean-uninstall.sh` (juga sebagai `stardesk-ubuntu clean-uninstall`): satu perintah hapus bersih yang merangkum semua langkah manual — launcher menu, entri Wine, shortcut Desktop, ikon, folder data lengkap (prefix, cache unduhan, log), salinan CLI, dan sisa clone bootstrap
- Setelah penghapusan, database aplikasi dan cache ikon GNOME dibangun ulang otomatis
- Opsi `--package` untuk sekalian `sudo apt purge stardesk-ubuntu`; skrip memindahkan dirinya ke /tmp dulu agar aman menghapus folder tempat ia sendiri berada

## v0.5.0 - 2026-12-01

- Log resmi: setiap menjalankan StarDesk, semua keluaran Wine dan error dicatat ke `~/.local/share/stardesk-ubuntu/logs/run.log` (dengan rotasi 5 MB), jadi kegagalan saat klik shortcut tidak lagi senyap
- Perintah baru `stardesk-ubuntu log` untuk membaca 100 baris log terakhir
- Saat gagal buka, muncul dialog error (zenity) yang menjelaskan penyebab awal dan menunjuk ke file log
- Klik kanan launcher bertambah aksi Lihat Log Terakhir
- `doctor` menampilkan lokasi dan cuplikan log terakhir; log uji nyala verify yang gagal disimpan ke `logs/last-verify.log`

## v0.4.2 - 2026-12-01

- Cegah launcher sampah: winemenubuilder Wine dimatikan di `install.sh`, `run.sh`, dan `verify.sh`, jadi Wine tidak lagi membuat entri menu tiruan setiap aplikasi berjalan
- `stardesk-ubuntu shortcut` sekarang ikut membersihkan entri menu buatan Wine yang sudah terlanjur ada, menyisakan satu launcher resmi

## v0.4.1 - 2026-12-01

- Perbaikan darurat: `verify.sh` pada v0.4.0 merujuk variabel yang tidak terdefinisi sehingga gagal jalan dan menggagalkan CI. Gunakan rilis ini, abaikan v0.4.0.

## v0.4.0 - 2026-12-01

- Perintah baru `stardesk-ubuntu verify`: memastikan StarDesk benar-benar bisa dipakai, termasuk uji nyala (aplikasi dijalankan dan harus tetap hidup 15 detik), dengan hasil tegas SIAP PAKAI / BELUM SIAP PAKAI
- `install.sh` sekarang menjalankan verifikasi otomatis di akhir install dan gagal secara eksplisit jika aplikasi belum terbukti menyala (bisa dilewati dengan `--no-verify`)
- `install.sh` mematikan wineserver lama untuk prefix sebelum menyiapkan prefix, mencegah sesi basi dari versi Wine sebelumnya yang membuat service Wine gagal start

## v0.3.0 - 2026-12-01

- Launcher Ubuntu yang lengkap: ikon SVG khusus, entri di menu aplikasi (Activities / Show Apps), dan shortcut di Desktop yang bisa diklik dua kali, lengkap dengan penanda trusted untuk GNOME
- Perintah baru `stardesk-ubuntu shortcut` untuk membuat atau memperbarui launcher kapan pun, tanpa install ulang
- `install.sh` otomatis membuat launcher di akhir instalasi
- `doctor.sh` sekarang memeriksa status launcher menu, shortcut Desktop, dan ikon
- `uninstall.sh` ikut membersihkan shortcut Desktop dan ikon
- Aksi klik kanan pada launcher: Cek Kondisi (Doctor)

## v0.2.0 - 2026-12-01

- Satu kali install tanpa argumen: Wine, semua kebutuhan, dan StarDesk resmi diunduh otomatis dari endpoint resmi StarDesk, lalu dipasang senyap (NSIS `/S`) dengan fallback wizard jika mode senyap gagal
- Unduhan divalidasi sebagai executable Windows (ukuran dan header MZ) dan disimpan di cache lokal, install ulang tidak mengunduh ulang
- Opsi baru: `--download-only` untuk mengunduh saja, dan `--no-download` untuk mode lokal ketat
- `--installer` tetap tersedia sebagai override untuk file yang sudah dimiliki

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
