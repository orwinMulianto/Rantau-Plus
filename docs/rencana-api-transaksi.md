# Rencana API Transaksi (item 5)

Status: **rencana, belum dikerjakan.** Menunggu keputusan kategori dan pengecekan desain Figma layar Catat Cepat dan Dashboard.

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

## Keputusan yang masih terbuka: kategori

Kategori bawaan saat ini: **Uang saku** (pemasukan), **Makan**, **Transportasi**, **Tagihan** (pengeluaran).

1. Pakai empat kategori ini dulu, tanpa migrasi.
2. Tambah kategori bawaan lewat migrasi `000005`, misalnya Kiriman orang tua, Beasiswa, Kerja paruh waktu, Kebutuhan kos, Kuliah, Hiburan, dan Lainnya. Nomor migrasi dipesan lewat GitHub Issue. **Usulan awal.**
3. Pengguna membuat kategori sendiri lewat `POST /finance/categories`.

Cocokkan pilihan ini dengan daftar kategori di desain Figma sebelum memutuskan.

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
| 5 | API Transaksi | Rencana (dokumen ini) |
| 6 | Pelunasan kewajiban dalam transaksi database | Menunggu item 5 |
| 7 | Periode baru, ubah profil dan zona waktu, hapus akun | Belum |
| 8 | Perluas korpus panduan AI dan dokumentasi API | Belum |
