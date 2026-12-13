# Analisis Gap: Prototipe Figma vs Implementasi Rantau+

Status: analisis per 29 November 2026. Sumber desain: halaman **Ui/UX Prototype** di file Figma [Rantau+ ISIT kelompok 5](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=4-5). Sumber kode: branch `develop`.

## Klasifikasi

- **Minor**: cukup diubah di UI Flutter, atau penyesuaian kecil di backend tanpa skema baru, kontrak API baru, atau rumus baru.
- **Major**: butuh endpoint baru, migrasi, rumus baru di domain keuangan, dependensi baru, atau infrastruktur baru (OAuth, notifikasi, penyimpanan file).

## Kesimpulan

- **Backend Go**: sebagian besar fondasi sudah ada. Auth, Financial Setup, ringkasan, AI Companion, dan Google Places tinggal disesuaikan. Gap major ada pada transaksi, tagihan, pengingat, batas harian, Rekomendasi Makan, Simulasi Hemat, rekap AI, dan profil.
- **Flutter**: major di hampir semua layar. Aplikasi saat ini baru berisi Beranda, Financial Setup (satu form), dan AI Companion (bottom sheet). Belum ada navigasi bawah, tema desain, atau aset maskot.
- **Desain**: perlu perbaikan angka, label status, dan beberapa fitur yang datanya tidak tersedia (bagian C).

## A. Perbandingan per fitur

Tautan alur di Figma:
- [Masuk akun](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-1740)
- [Setup](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-1891)
- [Beranda](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-2380)
- [Transaksi](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-2531)
- [Rencana](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-3079)
- [Safe-to-Spend](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-4379)
- [Runway](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-3752)
- [Rekomendasi Makan](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-5120)
- [AI Companion](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-3970)
- [Profil](https://www.figma.com/design/5xnUEOLH8BsBjrZDesSoam/Rantau----ISIT-kelompok-5?node-id=66-2614)

| # | Fitur di desain | Yang sudah ada | Gap | Backend | Flutter |
| --- | --- | --- | --- | --- | --- |
| 1 | Kerangka aplikasi: splash, navigasi bawah 5 tab dengan tombol Catat di tengah, tema teal/krem, maskot | `MaterialApp` dengan Beranda sebagai halaman awal, tombol Companion di kanan bawah, tema hijau bawaan, tanpa aset gambar | Kerangka navigasi, tema, warna status, aset maskot | – | Major |
| 2a | Masuk, "Ingat saya", Lupa dan Ganti Kata Sandi | API masuk, lupa, reset, refresh, dan keluar sudah lengkap. Flutter hanya punya layar Masuk, dan token hilang saat aplikasi ditutup | Layar lupa/reset sandi dan keluar. Penyimpanan token permanen (dependensi baru `flutter_secure_storage`) | Minor | Major |
| 2b | Daftar dalam satu form: nama, email, sandi, konfirmasi, persetujuan S&K | Backend dua langkah: `POST /register {email}`, token dikirim ke email, lalu `POST /verify-email {token, name, password}` | Desain belum punya layar "Cek email/verifikasi". Usul: form desain tetap dipakai, Flutter menyimpan nama dan sandi sementara, lalu menambah satu layar verifikasi. Kontrak auth tidak berubah | Minor | Major |
| 2c | Masuk dengan Google | Tidak ada | OAuth, penautan akun, akun tanpa sandi | Major | Major |
| 3a | Setup 4 langkah: saldo, periode, kewajiban dan dana cadangan, ringkasan | Satu form panjang dengan pratinjau. API `POST /setup/preview` dan `PUT /setup` sudah sesuai | Diubah menjadi wizard | – | Major |
| 3b | "Durasi perencanaan" 7/14/20/30 hari, tanggal pemasukan opsional | API mewajibkan `next_income_date` | Flutter mengubah durasi menjadi tanggal (hari ini + N hari). Kontrak tetap | – | Minor |
| 3c | "Alokasi melebihi saldo" memblokir tombol Lanjut | Backend menerima dana tersedia negatif. Flutter hanya memberi peringatan | Perlu keputusan aturan: blokir atau peringatan | Minor | Minor |
| 4 | Beranda: dana tersedia, batas harian, runway, kondisi keuangan (3 varian dan kosong), kewajiban terdekat, histori transaksi, kartu AI dan Resto | Ringkasan dan status tersedia di `GET /finance/summary`. Kewajiban dari `GET /finance/setup`. Belum ada histori dan warna status | Histori bergantung pada #5. Label status (bagian C2) | Minor | Major |
| 5 | Transaksi: riwayat, cari, filter, catat pemasukan/pengeluaran, detail, edit, hapus, layar sukses | Tabel `transactions` sudah ada, tanpa API. Kategori bawaan: Uang saku, Makan, Transportasi, Tagihan | API tambah/lihat/ubah/hapus, kategori baru (migrasi `000005`), judul transaksi, pencarian per nominal. Rencana: [rencana-api-transaksi.md](rencana-api-transaksi.md) | Major | Major |
| 6 | Detail Safe-to-Spend: "Rp25.000 telah digunakan dari Rp65.000", sisa harian, rincian hari ini, kondisi minus | `safe_to_spend_daily` = dana tersedia / sisa hari, dihitung ulang setiap ada transaksi | Rumus baru: batas dikunci sejak awal hari, ditambah `spent_today` dan `remaining_today` | Major (rumus) | Major |
| 7 | Rencana: daftar tagihan (filter Lunas/Belum Lunas), detail, Tandai Lunas, Hapus, Tambah Tagihan (judul, nominal, catatan, jatuh tempo, pengulangan) | Kewajiban hanya bisa diubah lewat `PUT /finance/setup`, yang mengganti semuanya. Kolom `status`, `paid_transaction_id`, dan `frequency` ada tetapi belum dipakai | API tagihan, pelunasan dalam transaksi database, kolom catatan, aturan pengulangan antarperiode | Major | Major |
| 8 | Pengingat: judul, kategori, tanggal, waktu, "ingatkan 1 hari sebelumnya", tab Mendatang/Selesai | Tabel `reminders` (`title`, `due_at`, `status`) tanpa API | Migrasi untuk kategori dan waktu pengingat, API, notifikasi lokal (dependensi baru `flutter_local_notifications`) | Major | Major |
| 9a | Detail Runway: runway, target, selisih, status, grafik pengeluaran | `runway_days`, `remaining_days`, `average_daily_spending` tersedia | Selisih runway dihitung di domain Go. Endpoint pengeluaran harian untuk grafik | Minor–sedang | Major |
| 9b | Simulasi Hemat: belanja per hari menghasilkan runway baru, dibandingkan dengan sebelumnya | Belum ada. `simulate_purchase` adalah simulasi lain (satu kali belanja) | Fungsi domain baru (dana tersedia / belanja harian) dan endpoint | Major (kecil) | Major |
| 10 | Rekomendasi Makan sebagai layar sendiri: izin lokasi, cari, anggaran, jarak, hasil, detail tempat, kosong | Places hanya bisa lewat chat. Radius tetap 2.000 m, 5 hasil. Sudah ada `price_range`, `maps_url`, dan atribusi | Endpoint baru yang memakai ulang `integration/places`, dengan parameter radius dan anggaran. Desain menampilkan harga per porsi dan "Pilihan Menu", yang tidak tersedia di Places, dan belum menampilkan atribusi | Sedang | Major |
| 11a | AI Companion layar penuh: chip saran, kartu jawaban, kartu "Lihat Safe-to-Spend", loading, offline | Bottom sheet dengan chip, kartu ringkasan dan simulasi, tombol aksi, tombol coba lagi | Diubah menjadi layar penuh. `actions` diarahkan ke navigasi. Kartu `places` yang sudah dikirim backend ditampilkan | Minor | Sedang |
| 11b | "Ringkasan 7 hari" dengan daftar transaksi, "Aku ingin lebih hemat" lalu pilih kategori | Belum ada | Fungsi AI baru untuk rekap pengeluaran per periode atau kategori. Bergantung pada #5 | Major | Minor |
| 11c | Chip "Atur ulang periode" | AI tidak boleh mengubah data | Dijadikan tombol navigasi ke Setup, bukan aksi AI | – | Minor |
| 12a | Profil dan Keluar | `GET /auth/me` dan `POST /auth/logout` sudah ada | Layar Flutter | – | Major |
| 12b | Foto profil | Belum ada | Butuh unggah dan penyimpanan file. Usul: avatar maskot atau inisial | Major, usul dihindari | – |
| 12c | Edit Profil: nama, email (terkunci), Nomor WhatsApp, Kota Perantauan | Belum ada endpoint ubah profil. Belum ada kolom WhatsApp atau kota | Endpoint ubah profil dan migrasi. Usul: WhatsApp dibuang karena tidak dipakai fitur mana pun; kota dipakai sebagai area bawaan Rekomendasi Makan | Sedang | Major |
| 12d | Pengaturan: periode, 4 notifikasi, mode terang/gelap, Bahasa Indonesia/English, privasi | Daftar sesi dan ganti sandi sudah ada. Belum ada tabel preferensi atau hapus akun | Tema cukup disimpan di Flutter. Notifikasi mengikuti #8. Bahasa English berarti menerjemahkan seluruh aplikasi dan jawaban AI, usul dibuang. Privasi: sesi, ganti sandi, hapus akun | Major (notifikasi, hapus akun) | Major |

## B. Ringkasan per lapisan

- **Sudah sesuai di backend, tinggal dibuatkan UI**: masuk, lupa dan reset sandi, data Setup, ringkasan Beranda, kondisi keuangan, Companion (ringkasan, simulasi, Places, offline), keluar, daftar sesi.
- **Backend major baru**: transaksi (#5), batas harian (#6), tagihan dan pelunasan (#7), pengingat dan notifikasi (#8), Simulasi Hemat (#9b), endpoint makan (#10), rekap AI (#11b), profil dan preferensi (#12c, #12d).
- **Usul dihapus atau ditunda dari desain**: masuk dengan Google, foto profil, Bahasa English, Nomor WhatsApp, "Pilihan Menu", dan harga per porsi.

## C. Masalah di desain

1. **Angka demo tidak konsisten.** Data demo resmi aplikasi: dana tersedia Rp1.300.000, Safe-to-Spend Rp65.000/hari, runway 16,25 hari, pemasukan 20 hari lagi, status Waspada.
   - Ringkasan Setup: Rp2.010.000 − Rp710.000 − Rp200.000 = Rp1.100.000, bukan Rp1.300.000.
   - Kewajiban di Beranda (Rp1.000.000 + Rp650.000) tidak sama dengan kewajiban di ringkasan Setup (Rp710.000).
   - Detail tagihan Kos bulanan Rp350.000, tetapi di daftar tertulis Rp1.000.000.
   - Beranda menulis runway 24 hari dengan status Aman. Layar Runway menulis 16,25 hari dengan status Waspada.
   - Kartu "Tagihan Aktif Rp65.000" di Rencana tidak cocok dengan daftar tagihan.
   - Simulasi Hemat: input Rp250.000, tetapi hasilnya ditulis "Jika belanja Rp50.000 per hari".
2. **Label status tidak cocok dengan perhitungan.** Desain memakai Aman, Perhatian, dan Habis, dan layar Runway memakai Waspada. Perhitungan di aplikasi memakai AMAN, WASPADA, BERISIKO, dan BELUM_CUKUP_DATA. Label "Habis" menyesatkan, karena BERISIKO berarti dana diperkirakan tidak cukup sampai pemasukan berikutnya, bukan uangnya sudah habis. Usul label: Aman, Waspada, Berisiko, Belum cukup data.
3. **Beranda tidak menampilkan tanggal pemasukan berikutnya**, padahal pertanyaan "apakah dana cukup sampai pemasukan berikutnya?" bergantung padanya. Angka runway juga perlu pembanding, misalnya "cukup 16 hari · pemasukan 20 hari lagi".
4. **Batas Harian di Beranda tetap Rp65.000** setelah ada pengeluaran hari itu, sedangkan layar Safe-to-Spend menulis sisa Rp40.000. Beranda sebaiknya menampilkan sisa hari ini.
5. **Layar yang belum ada**: verifikasi email, Edit Transaksi, Edit Tagihan, pesan error form transaksi dan tagihan, kondisi "Setup belum diisi" saat menekan Catat, pilihan kategori dan sumber pemasukan.
6. **Teks dan detail kecil**:
   - Contoh isian form Pemasukan dan Tambah Tagihan masih "Makan siang di kantin".
   - Salah ketik "11 Hari Tersisisa".
   - Huruf kapital di tengah kalimat ("Catat Pengeluaran Pertamamu Supaya Laporan Dan…").
   - Format nominal belum seragam ("- Rp 25.000" dan "–Rp25.000").
   - Tab yang aktif keliru di beberapa layar, misalnya layar Catat dan Safe-to-Spend menyorot tab Transaksi.
   - Grafik Pengeluaran di layar Runway masih kosong.
   - Syarat sandi minimal 15 karakter belum disebut di form Daftar.

## D. Urutan pekerjaan yang disarankan

| # | Item | Klasifikasi |
| --- | --- | --- |
| 5 | API Transaksi, kategori (migrasi `000005`), `spent_today` dan `remaining_today` | Major |
| 6 | Tagihan: API, pelunasan dalam transaksi database, catatan dan pengulangan | Major |
| 7 | Kerangka Flutter, tema desain, aset maskot, penyimpanan token, alur auth lengkap | Major (Flutter) |
| 8 | Layar Flutter: Beranda baru, Transaksi, Setup wizard, Detail Safe-to-Spend | Major (Flutter) |
| 9 | Detail Runway, grafik, Simulasi Hemat | Sedang |
| 10 | Rekomendasi Makan (endpoint dan layar), Companion layar penuh, rekap AI | Sedang–Major |
| 11 | Pengingat dan notifikasi lokal | Major |
| 12 | Profil, edit profil, preferensi, periode baru, hapus akun | Major |
| 13 | Perluas korpus panduan AI dan dokumentasi API | Minor |

Setiap item mengikuti alur kerja tim: branch `feat/<fitur>` dari `develop`, rencana disetujui sebelum coding, nomor migrasi dipesan lewat GitHub Issue, lalu PR ke `develop`.
