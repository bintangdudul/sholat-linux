# sholat-linux

⭐ If you like this project, consider giving it a star!

CLI jadwal sholat akurat untuk Linux.
Cocok untuk KDE Panel, GNOME, Waybar, i3, dll.

## Fitur
- Jadwal berbasis kota + negara, diambil dari API AlAdhan
- Saran otomatis untuk typo nama kota/negara (indeks lokal GeoNames)
- Setup 1x, langsung mengunduh kalender 12 bulan ke depan
- Offline-ready → jadwal dibaca dari cache lokal
- Tidak ada perhitungan waktu sholat manual di aplikasi
- Output 1 baris (panel friendly)
- Cross-distro

## Dependency
- bash
- curl
- jq
- gzip & awk (untuk saran lokasi lokal, umumnya sudah tersedia)
- date (standar di Linux)

### Install dependency
Arch:
```
sudo pacman -S bash curl jq
```
Debian/Ubuntu:
```
sudo apt install bash curl jq
```

### Instalasi Script
1. Clone repo:
```
git clone https://github.com/bintangdudul/sholat-linux.git
cd sholat-linux
```
2. Jalankan:
```
install.sh
```

### Setup Kota
Jalankan:
```
sholat-setup
```
Langkah-langkah:
1. Masukkan negara, lalu kota
   - Jika ada typo, script menampilkan daftar saran yang mungkin dimaksud
   - Pilih nomor saran, atau tekan Enter untuk mengetik ulang
2. Zona waktu IANA otomatis terisi dari data kota, bisa diubah manual
3. Pilih metode perhitungan dari daftar ID AlAdhan terurut ascending; metode yang disarankan untuk negara terpilih ditandai, dan default mengikuti negara (`4` untuk Saudi Arabia, `20` untuk Indonesia)
4. Pilih Asr school (`0` untuk Shafi/Maliki/Hanbali, `1` untuk Hanafi)
5. Script akan:
    - Memvalidasi lokasi ke AlAdhan
    - Mengunduh kalender 12 bulan ke depan
    - Memvalidasi respons API sebelum disimpan
    - Menyimpan config di `~/.config/sholat/config`
    - Menyimpan cache di `~/.cache/sholat/<lokasi>/YYYY-MM.json`

Jika lokasi tidak dikenali, typo, atau terjadi gangguan jaringan, script
menampilkan error yang spesifik dan meminta pilihan ulang. Konfigurasi lama
tidak ditimpa jika pengunduhan jadwal gagal.

### Cara Pakai Script Utama
Jalankan:
```
sholat-next
```
Output contoh:
```
Dzuhur • 1 jam 15 menit
```
- Script tetap bekerja offline selama kalender bulan berjalan sudah tersimpan.
- Output default tetap satu baris tanpa dekorasi, cocok untuk widget panel.
- Tersedia opsi `sholat-next --verbose` untuk menampilkan lokasi, zona waktu, metode, dan tanggal.

Lihat jadwal lengkap hari ini:
```
rover-mouse
```
Contoh output:
```
Jadwal Sholat Hari Ini
Madinah, Saudi Arabia · Asia/Riyadh
--------------------------
  05:40  Subuh
  07:03  terbit
  12:22  Dzuhur
  15:21  Ashar
  17:41  Maghrib
  19:11  Isya

Jadwal tersimpan lokal · 2026-12-26
```
- Waktu ditempatkan di depan (`HH:MM`) agar kolom selalu sejajar, termasuk di font proporsional.
- Baris waktu berikutnya ditandai `(berikutnya)` dengan warna/huruf tebal bila didukung.
- `terbit` diredupkan (dim/lowercase) agar tidak terlalu mencolok karena bukan awal waktu sholat.
- `rover-mouse --html` menghasilkan tabel HTML ber-font monospace untuk output utama applet `plasma-applet-commandoutput`.
- `rover-mouse --tooltip` menghasilkan teks polos tanpa ANSI untuk `tooltipCommand` applet tersebut; tooltip applet merender `mainText` sebagai `PlainText` sehingga HTML/warna tidak didukung.

### Tampilan & Warna
- Warna ANSI hanya aktif di terminal interaktif; otomatis nonaktif saat output dipipe/di-redirect, `TERM=dumb`, atau `NO_COLOR` diset.
- Tidak ada dependency styling eksternal; seluruh helper tampilan ada di `sholat-common`.
- `sholat-sync --quiet` tetap minim output untuk cron/systemd timer.

### Sinkronisasi Berkala
Jalankan manual:
```
sholat-sync
```
- Memastikan kalender bulan berjalan dan 12 bulan ke depan tersedia.
- Hanya mengunduh bulan yang belum ada atau tidak valid.
- Aman dijalankan saat offline: cache yang sudah valid tidak ditimpa.
- Error diklasifikasikan (`LOCATION_UNRESOLVED`, `NETWORK_ERROR`, `TIMEOUT`,
  `API_HTTP_ERROR`, `API_SERVER_ERROR`, `API_RESPONSE_INVALID`,
  `NORMALIZATION_ERROR`, `INCOMPLETE_MONTH`, `STORAGE_ERROR`, `CONFIG_ERROR`).
- Retry terbatas hanya untuk gangguan jaringan/timeout/5xx non-geocoding.
- Cocok dijadwalkan dengan cron atau systemd timer, misalnya:
```
0 3 * * * ~/.local/bin/sholat-sync --quiet
```

### Reset Cache Manual
Jika ingin hapus semua cache:
```
sholat-reset-cache
```
- Cache disimpan di `~/.cache/sholat/<lokasi>/YYYY-MM.json`
- Biasanya tidak perlu, karena `sholat-setup` mempertahankan cache lokasi lama sampai lokasi baru berhasil divalidasi.

### Pengujian
Jalankan pengujian lokal tanpa jaringan:
```
./tests/test-sync-errors.sh
```

### Data Lokasi
Daftar saran kota/negara disimpan di `data/locations.tsv.gz` dan dibangun dari
dataset publik [GeoNames](https://www.geonames.org/) dengan lisensi
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

## ❤️ Donation

This project is free and open source.  
If you find it useful, consider supporting the developer.

- GitHub Sponsors: https://github.com/sponsors/bintangdudul
- Trakteer: https://trakteer.id/bintangdudul/gift
- Saweria:https://saweria.co/bintangdudul

## 📄 License

This project is licensed under the MIT License.  
See the [LICENSE](LICENSE) file for details.
