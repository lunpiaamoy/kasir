# Kasir Lunpia Amoy

Aplikasi kasir dan stok berbasis web untuk Lunpia Amoy, Jl. Jagalan 70, Semarang. Bisa dibuka dari laptop, tablet, atau HP lewat browser, dan datanya tersimpan online di Supabase, jadi semua perangkat melihat data yang sama.

## Fitur

- **Kasir**: pilih produk per jenis (Lunpia Basah, Goreng, Frozen, Ngoyang), isi nama, WA, dan catatan pembeli, pilih **Langsung / Ambil nanti / Kirim**, pilih cara bayar **Tunai** (dengan kembalian), **QRIS**, **Transfer**, atau **Campuran** (tidak ada pilihan bawaan, supaya tunai tidak tercatat sebagai QRIS), lalu cetak struk atau kirim **nota lewat WhatsApp**: chat pembeli terbuka dengan isi nota sudah terketik, tinggal tekan Enter (di laptop lewat tab WhatsApp Web baru, di HP langsung aplikasi WhatsApp). Di atas halaman kasir muncul pengingat: uang awal belum diisi, pesanan terlewat, dan pesanan hari ini/besok.
- **Struk thermal 58 mm** mengikuti format nota toko: nomor nota berurutan per tahun, misalnya `(2026) 00001`. Kalau nota dihapus, nota berikutnya melanjutkan dari nomor terakhir yang masih tercatat. Saat mengubah nota, nomornya bisa diganti untuk mengisi nomor yang terloncat (aplikasi menampilkan nomor yang terloncat). Ongkir dicatat terpisah dan tidak masuk total.
- **Pesanan**: daftar pesanan yang akan diambil atau dikirim, dikelompokkan per tanggal, dengan tanda "Hari ini" dan "Terlewat". Pesanan bisa ditandai selesai, dicetak ulang, atau dibatalkan (stok dikembalikan). Nota langsung yang salah juga bisa **dibatalkan** dari daftar transaksi: kasir hanya nota hari ini, pemilik kapan saja. Pemilik juga bisa **mengubah** dan **menghapus** nota.
- **Pengaturan** (pemilik, tombol di bilah atas): kelola **staf** (tambah kasir **beserta password login-nya** — akun langsung dibuat tanpa perlu ke Supabase, ganti peran, **wewenang per kasir**, **ganti password** tiap akun, hapus), **unduh cadangan semua data**, dan **pulihkan dari cadangan** (data di file yang tidak ada di kasir ditambahkan kembali; data yang ada tidak diubah atau dihapus; daftar staf tidak ikut).
- **Kontak**: daftar pembeli yang disusun otomatis dari nama & nomor WA di transaksi (satu kontak per nomor), lengkap dengan jumlah transaksi, total belanja, dan tanggal terakhir beli. Bisa dicari, diurutkan, dan tombol **Pesan baru** langsung mengisi nama & WA di kasir, dan tombol **WhatsApp** membuka chat pembeli dengan salam "Hai Kak {nama}.".
- **Stok**: tambah stok, koreksi stok, **stok opname** (isi hitungan fisik, lihat selisihnya, lalu stok sistem disamakan), tambah atau ubah produk, dan peringatan stok menipis. Tombol **Kartu stok** di tiap produk menampilkan mutasi stok (masuk, terjual, batal, koreksi) per tanggal lengkap dengan saldo, untuk bulan ini, bulan lalu, 3 bulan, atau rentang tanggal pilihan. Stok dicatat di **dua tempat: Toko dan Rumah** (kolom Toko, Rumah, Total). Tambah stok bisa memilih lokasinya, tombol **Pindah** memindahkan stok rumah ↔ toko, stok opname dihitung per lokasi, dan hasil produksi bisa disimpan di toko atau rumah. Penjualan mengurangi stok toko.
- **Laporan**: penjualan hari ini, kemarin, 7 hari, bulan ini, tahun ini, tahun lalu, atau rentang tanggal pilihan, dengan grafik, **jam ramai** (transaksi per jam dengan tanda Ramai/Sepi), tunai dan QRIS terpisah, produk terlaris, rekap per hari/bulan, dan **unduh Excel (CSV)**. **Laba** (penjualan − bahan terpakai dari tab Produksi) juga tampil di Laporan untuk yang berwenang.
- **Produksi** (tab tersendiri): catat belanja bahan (kulit, telur, rebung, ayam, udang, …) dengan harga dan sisanya, serta berapa pcs tiap produk yang jadi. Tampilan berurutan: **1. pembelian bahan**, **2. produksi** (diproduksi vs terjual), **3. sisa bahan sekarang**, lalu catatan per tanggal. Hasil produksi langsung menambah stok; sisa bahan otomatis dibawa ke catatan berikutnya sebagai baris "sisa lalu".
- **Kas** (tab tersendiri): isi uang awal saat buka dan hitung uang di laci saat **tutup kasir**, keduanya **per pecahan** (100.000 sampai 1.000; koin ratusan tidak dihitung). Catat **kas keluar** (beli bahan, bensin, bayar kurir) supaya selisih jujur. Aplikasi menghitung uang yang seharusnya ada (uang awal + penjualan tunai + ongkir yang dibayar tunai − kas keluar) dan selisihnya. **Riwayat kas** bisa dilihat per **hari** (31 hari), **minggu**, **bulan**, atau **tahun** (jumlah hari, lebih/kurang, total selisih, kas keluar).

- **Online / offline**: tanda di bilah atas (hijau Online, merah Offline). Saat offline muncul peringatan bahwa transaksi belum bisa disimpan; kalau internet putus tepat saat menyimpan, tekan Simpan lagi dan nota tidak akan tercatat dua kali; begitu tersambung lagi data diambil ulang otomatis. Tombol **↻ Segarkan** mengambil ulang semua data dari server dan memeriksa versi aplikasi. Kalau ada versi baru, muncul tombol **Perbarui sekarang** (tidak perlu Cmd+Shift+R).
- **Sinkron otomatis antar perangkat**: transaksi, stok, kas, dan produksi dari kasir lain langsung muncul (Supabase Realtime), tanpa menekan ↻. Formulir yang sedang diisi tidak diganggu.
- **Pengingat cadangan**: pemilik diingatkan di halaman Kasir kalau belum pernah atau sudah lebih dari 7 hari tidak mengunduh cadangan; catatan aktivitas ikut tersimpan di file cadangan.

## Pemilik dan kasir

Pemilik selalu boleh semuanya. Wewenang tiap kasir diatur pemilik **per tab** di **Pengaturan → Staf → Wewenang**: centang tab yang boleh dibuka, lalu pilihan di dalamnya. Bawaannya:

| Tab | Boleh dibuka (bawaan) | Pilihan di dalam tab (bawaan) |
|---|:-:|---|
| Kasir | ✅ selalu | transaksi, cetak struk, kirim nota WA |
| Pesanan | ✅ | ✅ batalkan · ❌ ubah nota (termasuk nomor) · ❌ hapus nota |
| Kas | ✅ | ✅ uang awal · ✅ tutup kasir · ✅ kas keluar · ❌ ubah kas yang sudah ditutup · ❌ hapus riwayat kas |
| Produksi | ❌ | ❌ catat & ubah · ❌ hapus |
| Stok | ✅ | ✅ tambah stok masuk · ✅ pindah stok toko ↔ rumah · ❌ kurangi stok · ❌ stok opname · ❌ tambah produk · ❌ ubah produk & harga |
| Laporan | ✅ | ✅ unduh Excel · ❌ lihat laba |
| Kontak | ✅ | ❌ ubah kontak · ❌ hapus kontak |

Opsi tambahan per kasir: **wajib isi alasan saat membatalkan** (bawaan: wajib) dan **batas kas keluar per catatan** (bawaan: tanpa batas). Tersedia tombol contoh pengaturan **Kasir biasa**, **Kepala toko**, dan **Bagian produksi**.

**Catatan aktivitas** (Pengaturan, hanya pemilik): batal/ubah/hapus nota (isi nota yang dihapus disimpan), pengurangan stok & stok opname, produk baru & perubahan harga, perubahan kas yang sudah ditutup, dan ubah/hapus kas keluar dicatat otomatis oleh database beserta siapa dan kapan.

Pengaturan (staf, wewenang, password, cadangan, catatan aktivitas) khusus pemilik.

Batasan ini dipasang di database, bukan hanya dengan menyembunyikan tombol (kecuali membuka tab Pesanan/Stok/Laporan/Kontak, unduh Excel, dan lihat laba, yang diatur di aplikasi).

## Mode contoh

Kalau `config.js` belum diisi, aplikasi berjalan dalam **mode contoh**: data hanya tersimpan di browser perangkat itu. Mode ini cocok untuk mencoba-coba.

## Menyambungkan ke Supabase

1. Buat project baru di [supabase.com](https://supabase.com). Pilih region **Southeast Asia (Singapore)**.
2. Buka **SQL Editor → New query**, tempel seluruh isi [`supabase/schema.sql`](supabase/schema.sql), lalu klik **Run**.
3. Daftarkan email pemilik. Tetap di SQL Editor, jalankan:
   ```sql
   insert into public.staff (email, name) values ('email-kamu@gmail.com', 'Nama');
   ```
4. Jalankan juga seluruh isi [`supabase/002_pembaruan.sql`](supabase/002_pembaruan.sql), lalu [`supabase/003_pecahan_kas.sql`](supabase/003_pecahan_kas.sql), [`supabase/004_ubah_hapus_kas_kontak.sql`](supabase/004_ubah_hapus_kas_kontak.sql), [`supabase/005_alamat_kas_keluar_staf_hpp.sql`](supabase/005_alamat_kas_keluar_staf_hpp.sql), [`supabase/006_pembelian_produksi.sql`](supabase/006_pembelian_produksi.sql), [`supabase/007_produksi_ke_stok.sql`](supabase/007_produksi_ke_stok.sql), [`supabase/008_wewenang_staf.sql`](supabase/008_wewenang_staf.sql), [`supabase/009_wewenang_detail_nomor_nota.sql`](supabase/009_wewenang_detail_nomor_nota.sql), [`supabase/010_laba_di_laporan.sql`](supabase/010_laba_di_laporan.sql), [`supabase/011_aktivitas_alasan_batas.sql`](supabase/011_aktivitas_alasan_batas.sql), [`supabase/012_sinkron_cadangan.sql`](supabase/012_sinkron_cadangan.sql), [`supabase/013_stok_toko_rumah.sql`](supabase/013_stok_toko_rumah.sql), dan [`supabase/014_buat_akun_staf.sql`](supabase/014_buat_akun_staf.sql), lalu [`supabase/015_perbaiki_semua.sql`](supabase/015_perbaiki_semua.sql) (memasang ulang 002–014 sekaligus, untuk database yang dulu hanya sebagian terjalankan), [`supabase/016_siapa_online.sql`](supabase/016_siapa_online.sql), [`supabase/017_perangkat_aktif.sql`](supabase/017_perangkat_aktif.sql) (daftar siapa yang sedang login), [`supabase/018_pembayaran_dp_kemasan.sql`](supabase/018_pembayaran_dp_kemasan.sql) (DP, bayar campuran/transfer, kemasan dus), [`supabase/019_keamanan_data.sql`](supabase/019_keamanan_data.sql) (pembatasan data pembeli & buka laci tercatat), [`supabase/020_ringkasan_kontak.sql`](supabase/020_ringkasan_kontak.sql) (tab Kontak lebih ringan), [`supabase/021_ubah_nota_harga_baru.sql`](supabase/021_ubah_nota_harga_baru.sql) (ubah nota bisa pakai harga baru), [`supabase/022_hapus_produk.sql`](supabase/022_hapus_produk.sql) (hapus produk), [`supabase/023_riwayat_kontak.sql`](supabase/023_riwayat_kontak.sql) (riwayat belanja kontak), dan [`supabase/024_nota_dobel_batal.sql`](supabase/024_nota_dobel_batal.sql) (cegah nota dobel, batalkan nota langsung), dengan cara yang sama (kosongkan editor, tempel seluruh isi file, pastikan tidak ada teks yang terpilih, lalu Run). Untuk mengecek file mana yang sudah dijalankan, jalankan [`supabase/cek_pembaruan.sql`](supabase/cek_pembaruan.sql): baris berstatus **BELUM** perlu dijalankan (berurutan). Staf yang sudah terdaftar saat file 002 dijalankan menjadi **pemilik**.
   **Atau otomatis (disarankan):** simpan alamat database sekali di GitHub, lalu semua file pembaruan (termasuk yang baru nanti) dijalankan sendiri setiap ada merge ke `main`:
   1. Supabase → **Connect → Direct → Session pooler**, salin alamatnya, ganti `[YOUR-PASSWORD]` dengan password database (huruf dan angka saja; kalau lupa, **Reset database password**).
   2. GitHub → repo ini → **Settings → Secrets and variables → Actions → New repository secret**: nama `SUPABASE_DB_URL`, isi alamat tadi.
   3. Setelah itu, setiap merge menjalankan [`supabase/pasang_pembaruan.sh`](supabase/pasang_pembaruan.sh) lewat **Actions → Pembaruan database** (bisa juga dijalankan manual dengan **Run workflow**). File yang sudah dijalankan dicatat di tabel `app_migrations`, jadi tidak dijalankan dua kali. Kalau gagal, GitHub mengirim email dan database tidak berubah.
   4. **Perawatan harian** (otomatis, [`.github/workflows/perawatan.yml`](.github/workflows/perawatan.yml)): setiap hari database "disapa" supaya Supabase paket gratis tidak tertidur, dan setiap Minggu dibuat cadangan seluruh data. Supaya cadangan dibuat, tambahkan secret kedua `BACKUP_PASSWORD` (password bebas, simpan baik-baik; tanpa password ini cadangan tidak bisa dibuka). Cadangan ada di **Actions → Perawatan harian → (jalankan terakhir) → Artifacts**, disimpan 90 hari. Membukanya: `openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -in FILE.sql.gz.enc | gunzip > cadangan.sql`. Kalau `BACKUP_PASSWORD` belum diisi, jalannya di hari Minggu sengaja gagal supaya GitHub mengirim email. GitHub menghentikan jadwal otomatis kalau repo tidak ada perubahan 60 hari, jadi alur ini menyalakan ulang jadwalnya sendiri setiap hari; kalau tetap berhenti, nyalakan lagi di tab Actions.
5. Buat akun login untuk setiap staf di **Authentication → Users → Add user → Create new user**, dengan email yang sama dan centang **Auto Confirm User**.
6. Matikan pendaftaran umum di **Authentication → Sign In / Providers**: nonaktifkan **Allow new users to sign up**. Kalau tersedia di paket Anda, nyalakan juga **Leaked password protection**.
7. Salin **Project URL** dan **anon / publishable key** dari **Project Settings → API** ke `config.js`.

> `anon key` memang dirancang untuk dipakai di browser. **Jangan** pernah memasukkan `service_role` / `secret key` ke aplikasi ini.

### Menambah pegawai (kasir)

Di SQL Editor (staf baru otomatis menjadi kasir):
```sql
insert into public.staff (email, name) values ('email-pegawai@gmail.com', 'Nama Pegawai');
```
Lalu buat akun loginnya di **Authentication → Users** seperti langkah 5. Untuk menjadikan seseorang pemilik:
```sql
update public.staff set role = 'pemilik' where email = 'email-pegawai@gmail.com';
```

## Menjalankan di Synology (tanpa Supabase online)
Kasir bisa berjalan seluruhnya di NAS Synology (mis. DS920+ dengan Container Manager): aplikasi, database, login, dan sinkron antar perangkat, lewat satu alamat HTTPS. Semua berkasnya ada di folder [`synology/`](synology/), dengan panduan langkah demi langkah di [`synology/PANDUAN.md`](synology/PANDUAN.md): persiapan, pindah data dari Supabase (akun login ikut), cadangan harian, pembaruan otomatis dari GitHub, dan pemulihan.

## Printer struk langsung & laci uang

Tombol **🖨** di bilah atas menyambungkan aplikasi langsung ke printer thermal 58 mm (ESC/POS, mis. iWare C-58BT), tanpa jendela Print:

- **Bluetooth (cara 1)**: Bluetooth BLE. **Bluetooth (cara 2)**: Bluetooth klasik / port COM. **Kabel USB**.
- Hanya di **Chrome/Edge** (Android atau laptop). Safari (iPhone/iPad) dan Firefox tetap memakai jendela Print.
- Pilihan **Buka laci uang otomatis saat menyimpan nota tunai**: laci dicolok ke port RJ11 (DK) printer dan dibuka dengan perintah ESC/POS. Ada juga tombol **Buka laci** dan **Tes cetak**.
- Pengaturan printer tersimpan per perangkat.

## Keamanan data

- Semua tabel memakai Row Level Security: tanpa login sebagai staf terdaftar, data tidak bisa dibaca. `anon key` di `config.js` aman dipublikasikan; `service_role` key dan password database **tidak boleh** ada di repo.
- Data pembeli di transaksi lama hanya bisa dibaca pemilik dan staf dengan wewenang **Laporan** atau **Kontak**; staf lain hanya melihat transaksi 2 hari terakhir dan pesanan yang menunggu (019).
- Buka laci uang tanpa transaksi butuh wewenang dan selalu tercatat di Catatan aktivitas. Catatan aktivitas tidak bisa diubah/dihapus dari aplikasi.
- Akun Supabase dan GitHub pemilik memegang kunci seluruh data: pakai password kuat dan **verifikasi 2 langkah (2FA)**. Secret `SUPABASE_DB_URL` di GitHub memberi akses penuh ke database.
- File cadangan (.json) berisi data pembeli: simpan di tempat yang aman.

## Memasang di layar utama

Aplikasi bisa dipasang seperti aplikasi biasa, tanpa bilah alamat browser:

- **Android (Chrome)**: buka situsnya → menu ⋮ → **Tambahkan ke layar utama** / **Instal aplikasi**.
- **iPhone/iPad (Safari)**: buka situsnya → tombol **Bagikan** → **Tambah ke Layar Utama**.
- **Laptop (Chrome/Edge)**: ikon instal di ujung kanan bilah alamat.

## Mencetak struk

Tombol **Cetak** membuka jendela Print bawaan perangkat. Pilih printer thermal, ukuran kertas **58 mm**, dan margin **None**.

- **Laptop/PC + printer USB**: pasang driver printernya, maka printer akan muncul di jendela Print.
- **HP Android + printer Bluetooth**: pasang aplikasi print service seperti *RawBT*, lalu pilih printer itu di jendela Print.

## Teknis

HTML, CSS, dan JavaScript biasa, tanpa proses build, dengan [supabase-js](https://github.com/supabase/supabase-js) dari CDN. Semua perhitungan total, nomor nota, perubahan stok, ubah/hapus nota, dan pengecekan peran dijalankan di database (fungsi `create_order`, `update_order`, `delete_order`, `cancel_order`, `add_stock`, `stock_opname`), jadi aman dipakai beberapa kasir sekaligus.
