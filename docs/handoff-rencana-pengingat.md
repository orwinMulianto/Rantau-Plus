# Handoff frontend Rencana & Pengingat

Tanggal: 5 Desember 2026. Tujuan: melanjutkan integrasi penyimpanan pengingat setelah review UI di HP. Dokumen ini membedakan kontrak yang sudah ada dengan kontrak usulan. Tidak ada endpoint pengingat baru yang dibuat oleh paket frontend ini.

## Status implementasi

| Bagian | Status |
| --- | --- |
| Daftar, filter, tambah, detail, lunasi, hapus tagihan | UI dan adapter HTTP memakai route Go yang sudah ada |
| Daftar/kondisi kosong pengingat; form judul, kategori, tanggal, waktu, jeda | UI tersedia |
| Menambah, menyelesaikan, dan menghapus pengingat | Dapat dicoba melalui repository di memori pada preview lokal |
| Penyimpanan pengingat akun ke backend | Belum; adapter produksi sengaja menggunakan `UnavailableReminderRepository` |
| Notifikasi sistem, bunyi, pengingat saat aplikasi ditutup | Belum diimplementasikan |
| Data preview | Sementara dan terpisah dari aplikasi utama; hilang saat proses preview dimulai ulang |

Sumber frontend utama: `mobile/lib/features/plans/`. Aplikasi utama tetap dimulai dari `mobile/lib/main.dart`, menggunakan autentikasi sebenarnya. File `preview_finance.local.dart` tidak boleh dijadikan entrypoint produksi atau ditambahkan ke Git.

## Kontrak tagihan yang sudah tersedia

Route di `backend/internal/modules/finance/routes.go`; service/controller di `obligation.go` dan `obligation_controller.go`. Semua route berikut memakai sesi akun aktif. Jangan mengirim `user_id` dari Flutter.

| Operasi | Route | Data yang digunakan Flutter |
| --- | --- | --- |
| Daftar | `GET /api/v1/finance/obligations` | `data.items`, `data.total_pending` |
| Filter server opsional | `GET /api/v1/finance/obligations?status=PENDING` atau `PAID` | Home memakai daftar pending. Halaman Rencana memuat daftar sekali dan mengganti filter tampilan di perangkat. |
| Tambah | `POST /api/v1/finance/obligations` | Body: `name`, `amount`, `due_date`, `note`, `frequency`; respons: `data.obligation`, `data.summary` |
| Lunasi | `POST /api/v1/finance/obligations/{id}/pay` | Respons: `obligation`, `transaction`, `next`, `summary` |
| Hapus | `DELETE /api/v1/finance/obligations/{id}` | Respons: `data.summary` |

`frequency`: null untuk Sekali Bayar, `WEEKLY`, atau `MONTHLY`. Nominal adalah rupiah bulat positif; judul maksimal 100 karakter, catatan 200 karakter, jatuh tempo maksimal 366 hari setelah tanggal akun. Backend tetap menjadi otoritas validasi.

Pelunasan harus atomik: ubah status, catat transaksi pengeluaran, tautkan transaksi pelunasan, dan jadwalkan kemunculan berikutnya bila berulang. Backend yang sudah ada menangani ini. Klik berulang dan request bersamaan tidak boleh membuat pembayaran ganda. Menghapus tagihan lunas mempertahankan transaksi pengeluarannya.

Frontend menerapkan `summary` dari respons mutasi ke beranda, memuat ulang daftar tagihan, dan memperbarui histori ketika ada pembayaran. Tidak ada perhitungan ulang dana tersedia/runway di widget. `total_pending` berasal dari backend. Jangan mengganti nilai ini dengan jumlah angka contoh pada Figma.

## Kontrak frontend pengingat

File `mobile/lib/features/plans/data/reminder_repository.dart` menyediakan:

```dart
abstract interface class ReminderRepository {
  bool get available;
  Future<List<LifeReminder>> load();
  Future<LifeReminder> create(ReminderDraft draft);
  Future<void> complete(String id);
  Future<void> delete(String id);
}
```

`LifeReminder`: `id`, `title`, `category`, `dueAt`, `leadMinutes`, `completed`. `ReminderDraft` memuat data yang sama tanpa ID dan status. `available=true` hanya jika repository benar-benar dapat menyimpan; aplikasi utama sekarang memakai `available=false` agar tidak memberi konfirmasi simpan palsu.

Pilihan kategori frontend: `FINANCE` (Keuangan), `STUDY` (Kuliah), `HEALTH` (Kesehatan), `DAILY` (Kebutuhan Harian), `OTHER` (Lainnya). Pilihan jeda: 0, 15, 60, atau 1440 menit. Ini kontrak usulan yang harus disepakati tim backend, bukan enum server yang sudah tersedia.

## Usulan API pengingat — belum tersedia

Tabel `reminders` saat ini memiliki `id`, `user_id`, `title`, `due_at`, dan `status=PENDING|COMPLETED`. Periksa migrasi terbaru sebelum menambah kolom. Kategori dan jeda perlu migrasi berversi; pertimbangkan pula `completed_at` untuk audit.

| Operasi | Usulan route | Respons |
| --- | --- | --- |
| Muat daftar akun | `GET /api/v1/reminders` | `data.items` |
| Buat | `POST /api/v1/reminders` | `201`, `data.reminder` |
| Selesaikan | `POST /api/v1/reminders/{id}/complete` | `data.reminder` dengan status `COMPLETED` |
| Hapus | `DELETE /api/v1/reminders/{id}` | `204` |

Contoh body buat:

```json
{
  "title": "Bayar Uang Kos",
  "category": "FINANCE",
  "due_at": "2026-12-10T02:00:00Z",
  "lead_minutes": 1440
}
```

Contoh item respons:

```json
{
  "id": "uuid-pengingat",
  "title": "Bayar Uang Kos",
  "category": "FINANCE",
  "due_at": "2026-12-10T02:00:00Z",
  "lead_minutes": 1440,
  "status": "PENDING"
}
```

- Gunakan middleware sesi yang sama, batasi seluruh query dan mutasi berdasarkan akun dari sesi, dan kembalikan 404 untuk ID milik akun lain.
- Validasi judul wajib, maksimal 100 karakter; kategori dan jeda dari pilihan yang disepakati. Waktu kejadian dan waktu pemberitahuan tidak boleh sudah lewat untuk pembuatan baru.
- Kirim timestamp RFC3339 yang memiliki zona/offset. Adapter dapat mengirim `draft.dueAt.toUtc().toIso8601String()`. Jangan menambahkan label WIB secara hardcode atau menafsirkan string tanpa offset sebagai UTC.
- Server memvalidasi terhadap jam server dan zona akun. Jika zona akun berbeda dari perangkat, sesuaikan picker/konversi dan label sebelum mengaktifkan produksi. Preview saat ini menggunakan waktu perangkat.
- Pemetaan adapter: `completed = status == 'COMPLETED'`. Error respons mengikuti envelope `error.code` dan `error.message` yang dipakai `RantauApi`.
- Tentukan batas jumlah data dan pagination sebelum rilis jika daftar akan besar. Interface awal `load()` mengembalikan seluruh daftar; jangan diam-diam menghilangkan halaman berikutnya di adapter.
- Penyelesaian perlu idempoten. Pengingat selesai/dihapus harus membatalkan jadwal pemberitahuan terkait. Pembuatan juga perlu perlindungan duplikasi request pada backend bila mendukung retry.

## Menghubungkan adapter setelah backend siap

1. Buat `RemindersApi implements ReminderRepository` di fitur plans. Gunakan instance `RantauApi` yang sama; seluruh request privat memakai `private: true` agar token/refresh/logout tetap terpusat.
2. Parse `data.items` pada `load()`, `data.reminder` pada `create()`, dan tangani respons complete/delete sesuai kontrak yang sudah disepakati.
3. Pasang repository saat `AuthFrontendApp` masuk fase ready, misalnya `RantauApp(api: widget.api, summaryApi: widget.summaryApi, reminders: RemindersApi(widget.api))`. Jangan mengimpor class fixture preview ke source produksi.
4. Pertahankan state error per bagian: kegagalan pengingat tidak menyembunyikan tagihan. `PlansController` sudah menolak respons lama yang datang setelah refresh baru.
5. Uji simpan, tutup/buka aplikasi, login ulang akun sama, serta pergantian akun. Verifikasi data milik akun lain tidak dapat diakses.

## Pemberitahuan sistem merupakan pekerjaan terpisah

Menyimpan jadwal belum berarti notifikasi akan muncul. Tim perlu memilih notifikasi lokal atau pengiriman dari server, mengurus izin Android/iOS, menjadwalkan ulang perubahan waktu, membatalkan pengingat selesai/dihapus, dan menangani zona waktu/perubahan jam perangkat. Pilih izin hanya saat pengguna mengaktifkan pemberitahuan, bukan otomatis saat halaman dibuka.

Untuk pendekatan lokal, rencanakan penjadwalan ulang setelah restart perangkat dan sinkronisasi akun. Untuk pendekatan server, siapkan registrasi perangkat, penjadwal, dan pengiriman yang tidak ganda. Jangan menjanjikan alarm tepat waktu sebelum perilaku background kedua platform diuji di perangkat.

## Checklist penerimaan untuk teman backend

- Akun A tidak dapat membaca, menyelesaikan, atau menghapus pengingat akun B.
- Data tetap tersedia setelah aplikasi dimulai ulang dan refresh sesi terjadi.
- Error 400/401/404/409/5xx tampil tanpa konfirmasi simpan palsu; gangguan jaringan tidak menggandakan data.
- Tanggal/waktu dengan offset berbeda dipetakan ke waktu akun yang benar.
- Tab Mendatang/Selesai dan kartu Pengingat terdekat mengikuti data terbaru. Kartu tersebut menampilkan jarak hari ke pengingat pending terdekat, bukan angka 24 hari yang di-hardcode.
- Notifikasi, bila diimplementasikan, benar-benar diuji saat aplikasi foreground/background/ditutup, dan berhenti setelah selesai/dihapus.
