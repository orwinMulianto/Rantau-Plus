# Rencana API Transaksi (item 5)

Status: **tahap kategori sedang dikerjakan.** Migrasi `000005_transaction_categories` sudah dibuat. Endpoint transaksi belum dibuat dan masih menunggu keputusan 2–4 di bagian "Keputusan". Desain Figma sudah dianalisis di [analisis-gap-desain.md](analisis-gap-desain.md).

## Tujuan

Pengeluaran saat ini selalu 0 karena belum ada API untuk mencatat transaksi. Akibatnya status risiko selalu `BELUM_CUKUP_DATA`, sedangkan Financial Runway, Coverage, dan proyeksi saldo tidak bermakna. API ini mengisi tabel `transactions` yang sudah ada di skema.

## Endpoint

Semua endpoint memerlukan bearer token dan hanya membaca atau mengubah data milik pengguna di sesi.

| Endpoint | Fungsi |
| --- | --- |
| `GET /api/v1/finance/categories` | Daftar kategori pemasukan dan pengeluaran (bawaan dan milik pengguna) |
| `GET /api/v1/finance/transactions` | Riwayat periode aktif, terbaru di atas. Filter `type`, `category_id`, pencarian `q` pada catatan. Maksimal 50 per halaman |
| `POST /api/v1/finance/transactions` | Catat Cepat: `type`, `amount`, `category_id`, `date` (default hari ini), `note` (opsional) |
| `PATCH /api/v1/finance/transactions/:id` | Ubah transaksi |
| `DELETE /api/v1/finance/transactions/:id` | Hapus transaksi |

## Aturan

- Transaksi hanya dicatat saat ada periode aktif. Tanpa periode aktif, API membalas `409 SETUP_REQUIRED`.
- Tanggal transaksi berada di antara awal periode dan hari ini, menurut zona waktu akun. Tanggal masa depan ditolak.
- Nominal rupiah bulat lebih dari 0. Catatan maksimal 200 karakter.
- Jenis kategori harus cocok dengan jenis transaksi. Database sudah menolak kategori pribadi milik pengguna lain lewat `category_ownership_scope`.
- Respons tambah, ubah, dan hapus menyertakan ringkasan terbaru dari Financial Engine agar dashboard langsung diperbarui.
- Transaksi yang menjadi pelunasan kewajiban (`obligations.paid_transaction_id`) tidak dapat dihapus dan dibalas `409`.

## Keputusan

### 1. Kategori (diputuskan)

Kategori bawaan ditambah lewat migrasi `000005_transaction_categories` agar mengikuti desain Figma. Kategori buatan pengguna (`POST /finance/categories`) belum dikerjakan.

| Jenis | Kategori bawaan |
| --- | --- |
| Pengeluaran | Makanan & Minuman, Transportasi, Belanja Kebutuhan, Kos & Tempat Tinggal, Internet & Pulsa, Pendidikan, Hiburan, Tagihan, Lainnya |
| Pemasukan | Kiriman Orang Tua, Beasiswa, Gaji/Part-time, Lainnya |

- Kategori lama **Makan** dan **Uang saku** diganti nama menjadi **Makanan & Minuman** dan **Kiriman Orang Tua**. ID-nya tetap, jadi transaksi yang sudah ada tidak kehilangan kategori.
- **Tagihan** tetap dipakai untuk pelunasan kewajiban.
- Migrasi aman dijalankan ulang: tidak ada kategori yang terduplikasi.

Migrasi yang sama menambah kolom `financial_periods.planning_days` (1–90, boleh kosong) untuk menyimpan durasi perencanaan pilihan pengguna di Setup wizard (7/14/20/30 hari). Kolom ini belum diisi atau dibaca oleh API. `next_income_date` tetap menjadi dasar perhitungan.

Diuji oleh `TestMigrationSeedsDefaultCategories` (butuh `FINANCE_TEST_DATABASE_URL`).

### 2. Batas harian (terbuka)

Desain Detail Safe-to-Spend menulis "Rp25.000 telah digunakan dari Rp65.000" dengan sisa harian Rp40.000. Rumus sekarang menghitung ulang batas setelah setiap transaksi: (1.300.000 − 25.000) / 20 = Rp63.750. Untuk mengikuti desain, ringkasan perlu `daily_limit` (dikunci sejak awal hari), `spent_today`, dan `remaining_today`. Ini mengubah rumus keuangan dan kontrak API.

### 3. Judul transaksi (terbuka)

Riwayat dan Detail menampilkan judul ("Makan Siang") yang terpisah dari kategori dan catatan, tetapi form Catat tidak punya kolom judul. Usulan: judul diambil dari catatan, atau dari nama kategori jika catatan kosong. Dengan begitu tidak perlu kolom baru.

### 4. Pencarian (terbuka)

Kolom cari di desain bertuliskan "Cari transaksi atau nominal…". Usulan: `q` mencocokkan catatan, dan juga nominal jika `q` berupa angka.

## Pengerjaan

- Branch `feat/transactions-api` dari `develop`.
- File baru di `backend/internal/modules/finance/`: `transaction.go`, `transaction_repository.go`, `transaction_controller.go`, beserta pendaftaran route.
- Tahapan: kategori, lalu catat dan daftar, lalu ubah dan hapus. Laporkan hasil setiap tahap.
- Pengujian: tes unit untuk validasi, tes PostgreSQL (`FINANCE_TEST_DATABASE_URL`) untuk alur catat, filter, ubah, hapus, kepemilikan data antar pengguna, dan ringkasan yang ikut berubah. Jalankan `go test ./...` dan `go vet ./...`.
- Perbarui README dengan endpoint baru.

## Urutan pekerjaan berikutnya

| # | Item | Status |
| --- | --- | --- |
| 1 | Batas chat AI per akun dan sesi | Selesai (PR #8) |
| 2 | Kewajiban periode lama ikut ke setup baru | Selesai (PR #10) |
| 3 | Penyaring angka akun karangan AI | Selesai (PR #13) |
| 4 | Batas login per email dan IP | Selesai (PR #14) |
| 5 | API Transaksi, kategori, batas harian (`spent_today`, `remaining_today`) | Dikerjakan: tahap kategori (dokumen ini) |
| 6 | Tagihan: API, pelunasan dalam transaksi database, catatan dan pengulangan | Menunggu item 5 |
| 7 | Kerangka Flutter, tema desain, aset maskot, penyimpanan token, alur auth lengkap | Belum |
| 8 | Layar Flutter: Beranda baru, Transaksi, Setup wizard, Detail Safe-to-Spend | Belum |
| 9 | Detail Runway, grafik, Simulasi Hemat | Belum |
| 10 | Rekomendasi Makan (endpoint dan layar), Companion layar penuh, rekap AI | Belum |
| 11 | Pengingat dan notifikasi lokal | Belum |
| 12 | Profil, edit profil, preferensi, periode baru, hapus akun | Belum |
| 13 | Perluas korpus panduan AI dan dokumentasi API | Belum |

Urutan 5–13 disusun dari [analisis-gap-desain.md](analisis-gap-desain.md).
