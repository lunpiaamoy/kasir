# Memindah Kasir Lunpia Amoy ke Synology (DS920+)

Setelah pindah, seluruh kasir berjalan di Synology: aplikasi, database, login staf, dan sinkron antar HP.
Supabase online tidak dipakai lagi oleh kasir, jadi slotnya bisa dipakai aplikasi lain.
Kasir tetap dibuka lewat browser HP atau komputer, hanya alamatnya yang berganti.

Perkiraan waktu: 1–2 jam. Lakukan setelah toko tutup, karena data dipindah saat itu.

## Yang perlu ada
- DSM 7.2 dengan paket **Container Manager** (Pusat Paket → Container Manager → Instal).
- Alamat HTTPS untuk kasir, misalnya `https://kasir.namaanda.synology.me`, seperti yang dipakai program stok Samsung.
  HTTPS wajib: tanpa HTTPS, login tersimpan, printer Bluetooth, dan pemasangan di layar HP tidak berjalan.
- Kasir memakai sekitar 400 MB RAM. DS920+ bawaan (4 GB) cukup.

## Cara menjalankan perintah di Synology (tanpa SSH)
Semua langkah di bawah memakai **Panel Kontrol → Penjadwal Tugas → Buat → Tugas yang dipicu → Skrip yang ditentukan pengguna**:
- Tab *Umum*: Pengguna **root**, centang *Aktif* boleh dimatikan.
- Tab *Pengaturan tugas*: tempel perintahnya, centang *Kirim rincian dengan email* kalau mau.
- Simpan, pilih tugasnya, tekan **Jalankan**. Hasilnya bisa dilihat di **Tindakan → Lihat hasil**.

(Kalau sudah biasa memakai SSH, perintah yang sama bisa dijalankan dengan `sudo` di terminal.)

## Langkah 1 — Ambil program kasir
Buat folder bersama `docker` (kalau belum ada) di File Station, lalu jalankan tugas:
```
docker run --rm -v /volume1/docker:/git alpine/git:2.47.2 clone https://github.com/lunpiaamoy/kasir.git /git/kasir
```
Hasilnya folder `/volume1/docker/kasir`.

## Langkah 2 — Siapkan kunci rahasia
Ganti alamatnya dengan alamat HTTPS kasir Anda:
```
sh /volume1/docker/kasir/synology/siapkan.sh https://kasir.namaanda.synology.me
```
Ini membuat berkas `.env` (kunci rahasia acak) dan `data/config.js`. Jangan bagikan `.env` ke siapa pun.

## Langkah 3 — Nyalakan kasir di Container Manager
Container Manager → **Proyek → Buat**:
- Nama proyek: `kasir-lunpia`
- Jalur: `/docker/kasir/synology`
- Sumber: *Gunakan docker-compose.yml yang ada* → Berikutnya → Selesai.

Tunggu sampai kelima container (`db`, `auth`, `rest`, `realtime`, `web`) berwarna hijau.
Pertama kali perlu beberapa menit untuk mengunduh.

## Langkah 4 — Alamat HTTPS
1. **Panel Kontrol → Portal Login → Lanjutan → Proksi Terbalik → Buat**
   - Sumber: protokol **HTTPS**, nama host `kasir.namaanda.synology.me`, port **443**
   - Tujuan: protokol **HTTP**, nama host `localhost`, port **8150**
   - Tab *Header khusus* → **Buat → WebSocket** (wajib, untuk sinkron antar HP)
2. **Panel Kontrol → Keamanan → Sertifikat**: pastikan ada sertifikat Let's Encrypt untuk alamat itu.
   Lalu di **Pengaturan**, pilih sertifikat itu untuk layanan proksi terbalik tadi.
3. Buka alamatnya di browser. Halaman login kasir harus muncul.

## Langkah 5 — Pindahkan data dari Supabase
1. Di Supabase: **Connect → Session pooler**, salin alamatnya, lalu ganti `[YOUR-PASSWORD]` dengan password database.
   (Ini alamat yang sama seperti untuk GitHub dulu. Kalau lupa password: *Reset database password*.)
2. Di File Station, buat berkas teks `sumber.txt` di folder `/docker/kasir/synology`, isinya alamat tadi (satu baris).
   Berkas ini otomatis dihapus begitu dibaca.
3. Jalankan tugas:
   ```
   sh /volume1/docker/kasir/synology/pindah-data.sh
   ```
4. Buka hasilnya. Setiap tabel harus tertulis **cocok**, dan di akhir harus ada tulisan **Semua data cocok**.
   Data di Supabase tidak diubah.
5. **Wajib:** jalankan `sh /volume1/docker/kasir/synology/perbarui.sh`. Ini menutup akses data tanpa login.

Kalau sebelumnya sudah mencoba Synology dari nol, data ujinya harus dihapus dulu: pakai `pindah-data.sh --kosongkan`.

## Langkah 6 — Coba
1. Buka alamat kasir yang baru dan login dengan email & password yang biasa.
2. Periksa: produk, stok, nota terakhir, kas, kontak, dan laporan.
3. Buka di dua HP. Buat penjualan di satu HP; HP lain harus langsung menampilkannya.
4. Di setiap HP dan komputer kasir: login sekali lagi, pasang ulang ke layar utama,
   dan sambungkan ulang printer, karena alamatnya baru.

Mulai saat ini semua staf memakai alamat baru. **Jangan pakai lagi alamat lama** (lunpiaamoy.github.io/kasir),
supaya data tidak terpecah di dua tempat.

## Langkah 7 — Tugas otomatis
Buat dua tugas **Jadwal** (bukan *dipicu*) di Penjadwal Tugas, pengguna **root**:

| Tugas | Jadwal | Perintah |
|---|---|---|
| Cadangan kasir | Setiap hari 23.30 | `sh /volume1/docker/kasir/synology/cadangan.sh` |
| Perbarui kasir | Setiap hari 03.00 | `sh /volume1/docker/kasir/synology/perbarui.sh` |

- **Cadangan** disimpan di `/docker/kasir/synology/data/cadangan`, 30 hari terakhir.
  Salin folder itu ke USB atau cloud dengan **Hyper Backup**, supaya aman kalau NAS rusak.
- **Perbarui** mengambil versi aplikasi terbaru dari GitHub dan memasang pembaruan databasenya sendiri.
  Jadi perubahan yang saya buat tetap sampai ke kasir, tanpa SQL manual.

## Kalau perlu
- **Pulihkan dari cadangan:** `YAKIN=ya sh /volume1/docker/kasir/synology/pulihkan.sh /volume1/docker/kasir/synology/data/cadangan/kasir-TANGGAL.dump`
- **Lupa password pemilik:** `printf 'passwordbaru\n' | sh /volume1/docker/kasir/synology/buat-pemilik.sh email@pemilik.com`
  (Password staf lain diatur pemilik dari Pengaturan di aplikasi.)
- **Mulai dari nol** (tanpa data lama): lewati Langkah 5, jalankan `sh .../perbarui.sh`, lalu buat akun pemilik dengan `buat-pemilik.sh`.

## Setelah semuanya lancar (mis. seminggu)
- Supabase lama boleh di-*pause* atau dihapus, supaya slotnya kosong.
- Hapus secret `SUPABASE_DB_URL` di GitHub, dan nonaktifkan workflow *Pembaruan database* dan *Perawatan harian*
  (keduanya hanya untuk Supabase online).
