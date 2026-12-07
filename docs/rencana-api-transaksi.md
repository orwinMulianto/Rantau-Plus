# Rencana API Transaksi (item 5)

Status: **selesai di backend.** Sudah ada: migrasi `000005_transaction_categories`, field batas harian di ringkasan, `GET /categories`, serta `GET`, `POST`, `PATCH`, dan `DELETE` transaksi. Layar Flutter dikerjakan di item 7–8. Desain Figma sudah dianalisis di [analisis-gap-desain.md](analisis-gap-desain.md).

## Tujuan

Pengeluaran saat ini selalu 0 karena belum ada API untuk mencatat transaksi. Akibatnya status risiko selalu `BELUM_CUKUP_DATA`, sedangkan Financial Runway, Coverage, dan proyeksi saldo tidak bermakna. API ini mengisi tabel `transactions` yang sudah ada di skema.

## Endpoint

Semua endpoint memerlukan bearer token dan hanya membaca atau mengubah data milik pengguna di sesi.

| Endpoint | Fungsi |
| --- | --- |
| `GET /api/v1/finance/categories` | Daftar kategori pemasukan dan pengeluaran (bawaan dan milik pengguna) |
| `GET /api/v1/finance/transactions` | Riwayat periode aktif, terbaru di atas. Filter `type`, `category_id`, pencarian `q` (lihat keputusan 4). Maksimal 50 per halaman |
| `POST /api/v1/finance/transactions` | Catat Cepat: `type`, `amount`, `category_id`, `date` (default hari ini), `note` (opsional) |
| `PATCH /api/v1/finance/transactions/:id` | Ubah transaksi |
| `DELETE /api/v1/finance/transactions/:id` | Hapus transaksi |

## Aturan

- Transaksi hanya dicatat saat ada periode aktif. Tanpa periode aktif, API membalas `409 SETUP_REQUIRED`.
- Tanggal transaksi berada di antara awal periode dan hari ini, menurut zona waktu akun. Tanggal masa depan ditolak.
- Nominal rupiah bulat lebih dari 0. Catatan maksimal 200 karakter.
- Jenis kategori harus cocok dengan jenis transaksi. Database sudah menolak kategori pribadi milik pengguna lain lewat `category_ownership_scope`.
- Respons tambah, ubah, dan hapus menyertakan ringkasan terbaru dari Financial Engine agar dashboard langsung diperbarui.
- Transaksi yang menjadi pelunasan kewajiban (`obligations.paid_transaction_id`) tidak dapat dihapus, dan hanya catatannya yang dapat diubah. Keduanya dibalas `409 OBLIGATION_PAYMENT`.
- Hanya transaksi periode aktif yang dapat diubah atau dihapus (`409 PERIOD_CLOSED`). ID milik pengguna lain dibalas `404 TRANSACTION_NOT_FOUND`.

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

### 2. Batas harian (diputuskan: dikunci sejak awal hari)

Desain Detail Safe-to-Spend menulis "Rp25.000 telah digunakan dari Rp65.000" dengan sisa harian Rp40.000. Rumus lama menghitung ulang batas setelah setiap transaksi: (1.300.000 − 25.000) / 20 = Rp63.750, sehingga tidak cocok dengan desain.

Ringkasan (`Summary` di Financial Engine dan respons `/finance/summary`) mendapat tiga field baru. Semuanya dihitung dari transaksi yang ada, tanpa tabel atau kolom baru.

| Field | Rumus |
| --- | --- |
| `spent_today` | Jumlah pengeluaran bertanggal hari ini (zona waktu akun), **kecuali** transaksi pelunasan kewajiban (`obligations.paid_transaction_id`) |
| `daily_limit` | max(dana tersedia + `spent_today`, 0) / sisa hari |
| `remaining_today` | `daily_limit` − `spent_today`. Boleh negatif, artinya batas harian terlampaui |

- Pengeluaran hari ini tidak menurunkan batas hari ini. Pemasukan yang masuk hari ini langsung menaikkan batas.
- Pelunasan tagihan tidak dihitung di `spent_today` karena uangnya sudah disisihkan lewat "kewajiban belum dibayar". Jika dihitung, sisa harian akan berkurang dua kali.
- `safe_to_spend_daily` tetap ada dengan rumus lama, karena AI Companion dan simulasi belanja memakainya.
- Data demo tetap konsisten: tanpa pengeluaran hari ini, `daily_limit` = Rp65.000.
- Tabel rumus di CLAUDE.md diperbarui bersamaan dengan kodenya.

### 3. Judul transaksi (diputuskan: dari catatan atau kategori)

Riwayat dan Detail menampilkan judul ("Makan Siang") yang terpisah dari kategori dan catatan, tetapi form Catat tidak punya kolom judul. Respons transaksi mendapat field `title` = catatan, atau nama kategori jika catatan kosong. Dihitung di backend, tanpa kolom baru.

### 4. Pencarian (diputuskan: catatan, kategori, dan nominal)

Kolom cari di desain bertuliskan "Cari transaksi atau nominal…".

- `q` berupa teks dicocokkan ke catatan dan nama kategori, tanpa membedakan huruf besar-kecil.
- `q` berupa angka (`25000`, `25.000`, atau `Rp25.000`) dicocokkan **persis** ke nominal.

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
| 5 | API Transaksi, kategori, batas harian (`spent_today`, `remaining_today`) | Selesai di backend (dokumen ini) |
| 6 | Tagihan: API, pelunasan dalam transaksi database, catatan dan pengulangan | Selesai di backend (migrasi `000006`, lihat README bagian Tagihan) |
| 7 | Kerangka Flutter, tema desain, aset maskot, penyimpanan token, alur auth lengkap | Selesai di Flutter (lihat README bagian Dashboard Flutter). Masuk dengan Google dan deep link token ditunda |
| 8 | Layar Flutter: Beranda baru, Transaksi, Setup wizard, Detail Safe-to-Spend | Belum |
| 9 | Detail Runway, grafik, Simulasi Hemat | Simulasi Hemat selesai (PR #16, #19). Detail Runway (`GET /finance/runway`: selisih runway dan pengeluaran harian) di branch `feat/runway-harian` |
| 10 | Rekomendasi Makan (endpoint dan layar), Companion layar penuh, rekap AI | Rekap AI (fungsi `spending_recap` di chat, lihat README bagian Rekap pengeluaran) di branch `feat/rekap-ai` |
| 11 | Pengingat dan notifikasi lokal | Belum |
| 12 | Profil, edit profil, preferensi, periode baru, hapus akun | Belum |
| 13 | Perluas korpus panduan AI dan dokumentasi API | Belum |

Urutan 5–13 disusun dari [analisis-gap-desain.md](analisis-gap-desain.md).
