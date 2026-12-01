# Wayland, XWayland, dan Xorg di Ubuntu 24.04

Ubuntu 24.04 memakai Wayland sebagai sesi bawaan untuk sebagian besar hardware.

Aplikasi Windows di Wine berjalan lewat XWayland. Untuk aplikasi remote desktop, ada dua titik sensitif:

- Screen capture: aplikasi di dalam Wine mungkin hanya melihat layar XWayland, bukan seluruh desktop Wayland.
- Input injection: pengiriman klik dan ketikan ke aplikasi di luar jendela Wine bisa dibatasi Wayland.

## Rekomendasi uji pertama

1. Jalankan `./doctor.sh` dan catat baris `Sesi:`.
2. Jika koneksi atau tampilan layar bermasalah di Wayland, coba sesi Xorg:
   - Log out.
   - Di layar login, klik nama pengguna, lalu klik ikon roda gigi di kanan bawah.
   - Pilih `Ubuntu on Xorg`.
   - Login lagi, jalankan `./doctor.sh` untuk memastikan sesi berubah, lalu jalankan `./run.sh`.
3. Catat hasil di kedua sesi pada `docs/qa-checklist.md` atau issue. Perbedaan hasil Wayland vs Xorg adalah data QA yang penting, bukan kegagalan pengguna.

## Catatan

- Repo ini tidak mengubah sesi grafis pengguna secara otomatis. Perubahan sesi adalah keputusan pengguna.
- Jika StarDesk hanya bekerja di Xorg, batasan itu akan ditulis secara eksplisit di README pada rilis berikutnya.
