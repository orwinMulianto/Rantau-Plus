# API Pengingat personal (B4)

Kontrak kandidat backend, terkait reservasi migrasi **Issue #38: `000007_reminders_api`**. Dokumen ini menjelaskan target implementasi; hasil eksekusi tes dan status review dilaporkan di PR. Bukan bukti notifikasi perangkat atau integrasi Flutter sudah tersedia.

## Cakupan

Semua route berawalan `/api/v1/reminders`, memakai `Authorization: Bearer <access>` dari akun terverifikasi dan `Cache-Control: no-store`, termasuk error autentikasi. Akun diambil dari sesi, bukan `user_id` klien. Tidak memerlukan Financial Setup atau AI Service. Satu instance `RantauApi` akun tetap dipakai frontend.

| Operasi | Route | Sukses |
| --- | --- | --- |
| Daftar | GET `/api/v1/reminders` | 200, `data.items`, `data.next_cursor` |
| Buat | POST `/api/v1/reminders` | 201, `data.reminder` |
| Ulang buat yang identik | POST dengan key dan isi kanonis sama | 200, resource yang sama |
| Selesaikan | POST `/api/v1/reminders/{id}/complete` | 200, `data.reminder` |
| Hapus | DELETE `/api/v1/reminders/{id}` | 204, tanpa body |

PATCH/edit pengingat tidak termasuk tahap ini, mengikuti handoff UI terbaru yang memakai operasi `complete`. Perubahan terhadap usulan PATCH pada pembagian awal perlu diperhatikan saat review tim. Tidak ada endpoint publik/demo pengingat.

## Membuat dan mengulang request

Header `Idempotency-Key` wajib berupa satu UUID valid, tidak boleh kosong atau dikirim berulang. Buat satu key untuk satu tindakan pengguna; simpan dan pakai ulang key yang sama saat retry karena koneksi putus. Key bukan otorisasi. Akun berbeda memiliki ruang key terpisah.

Body JSON harus tepat satu objek dengan empat field berikut, tanpa field asing, field ganda atau data tambahan setelah objek. Batas body 4.096 byte.

```json
{
  "title": "Belajar basis data",
  "category": "STUDY",
  "due_at": "2026-12-10T09:00:00+08:00",
  "lead_minutes": 60
}
```

- `title`: teks dipangkas di ujung; 1–100 karakter Unicode setelah trim, tanpa karakter kontrol.
- `category`: `FINANCE`, `STUDY`, `HEALTH`, `DAILY`, atau `OTHER`.
- `due_at`: RFC3339 dengan offset eksplisit atau `Z`. String tanpa zona tidak diterima. Respons disajikan dalam UTC; jangan menambahkan WIB secara hardcode.
- Presisi waktu dikanonisasi ke mikrodetik sesuai PostgreSQL sebelum penyimpanan dan pembandingan replay; digit pecahan di bawah mikrodetik dipangkas.
- `lead_minutes`: integer wajib `0`, `15`, `60`, atau `1440`; nol bukan field yang hilang.
- Untuk pengingat baru, waktu kejadian dan `due_at - lead_minutes` harus setelah jam server. Batas horizon 366 hari kalender menggunakan zona akun. Waktu perangkat bukan otoritas server.

Replay key yang sama dan isi kanonis sama mengembalikan resource yang sama tanpa membuat baris baru. Perbedaan offset yang mewakili waktu sama tidak dimaksudkan menjadi tindakan baru. Replay pengingat yang sudah ada tidak ditolak hanya karena waktu kejadian kemudian lewat. Body berbeda dengan key sama ditolak `409 IDEMPOTENCY_CONFLICT`.

Saat retry, jangan mengganti key secara otomatis: itu dapat menciptakan tindakan baru. Jika pengguna memang membuat pengingat lain, gunakan key baru. Penyelesaian atau penghapusan tidak mengotorisasi pembuatan ulang dengan key lama.

## Item dan status

Item memuat `id`, `title`, `category`, `due_at`, `lead_minutes`, `status`, dan `completed_at` nullable; waktu pembuatan/perubahan dapat disertakan. Tidak mengembalikan `user_id`, key idempotensi, atau tombstone penghapusan.

Status adalah `PENDING` atau `COMPLETED`. `completed_at` diset pertama kali saat menyelesaikan pengingat; request penyelesaian berulang tidak mengganti waktu penyelesaian/perubahan. Pengingat lama yang sudah selesai sebelum migrasi boleh memiliki `completed_at: null`, karena waktunya tidak diketahui, bukan karena belum selesai.

ID milik akun lain dan ID yang tidak ada dibalas 404 tanpa mengungkap pemilik. Pengingat yang sudah dihapus tidak dapat diselesaikan.

## Penghapusan dan idempotensi

Penghapusan adalah **soft-delete**. Item tidak ditampilkan lagi, tetapi baris dan key idempotensinya dipertahankan agar retry create lama tidak menghidupkan data kembali. DELETE ulang tombstone milik akun yang sama tetap 204; ID asing/tidak ditemukan 404. POST dengan key milik tombstone ditolak 409.

Ini bukan janji penghapusan fisik segera. Jika baris pengguna dihapus secara fisik, foreign key `ON DELETE CASCADE` yang sudah ada tetap menghapus seluruh baris pengingat miliknya. Fitur hapus akun sendiri bukan bagian B4.

## Daftar dan pagination

Query yang didukung hanya `status`, `limit`, `cursor`. Parameter kosong saat dikirim, ganda, asing, atau encoding rusak ditolak; raw query maksimal 4.096 byte.

- `status` absen: semua item nondeleted; jika diisi hanya `PENDING` atau `COMPLETED`.
- `limit` absen: 50; integer 1–100.
- Urutan stabil untuk semua filter: `due_at ASC`, lalu `id ASC`.
- `items` selalu array, termasuk `[]` saat kosong. `next_cursor` adalah null di halaman terakhir.
- Cursor terikat akun, filter dan posisi pasangan waktu/ID. Jangan memakainya setelah mengganti filter/akun. Cursor tidak menggantikan pembatasan akun pada query SQL.
- Adapter `load()` harus membaca semua halaman atau interface UI diubah secara eksplisit menjadi paginated. Jangan diam-diam mengambil halaman pertama saja.
- Keyset bukan snapshot lintas request: perubahan status/penambahan/penghapusan saat paging dapat mengubah daftar. Refresh dari halaman pertama untuk tampilan terbaru.

## Error dan keadaan gagal

Error mengikuti envelope `{"error":{"code":"...","message":"..."}}`, tanpa detail SQL/kredensial. Kode: `400 INVALID_REMINDER` / `INVALID_REMINDER_QUERY`, `401 INVALID_SESSION`, `404 REMINDER_NOT_FOUND`, `409 IDEMPOTENCY_CONFLICT`, `408 REMINDER_CANCELLED`, `504 REMINDER_TIMEOUT`, `500 REMINDER_ERROR`. B4 belum menambah pembatas mutasi per akun khusus pengingat; jangan menganggap kuota chat/makanan berlaku untuk route ini. Client tidak boleh melakukan retry loop.

Frontend harus menangani 204 tanpa memanggil parser `RantauApi.data()` yang mengharapkan objek. Tetap bedakan kegagalan jaringan, data kosong, sesi kedaluwarsa, validasi dan konflik idempotensi. Jangan mengisi data contoh atau menampilkan sukses jika request gagal.

## Migrasi dan penerimaan

Migrasi versi baru menambah kategori (backfill `OTHER`), lead time (backfill 0), `completed_at` nullable, UUID request key unik per akun, dan `deleted_at` nullable. Waktu penyelesaian baris lama yang tidak diketahui tidak direka. Enam migrasi lama tidak ditulis ulang; entity legacy yang dipakai langkah awal tetap tidak mengandung kolom tambahan. Data lama dengan judul invalid ditolak oleh constraint baru secara transaksional; jangan otomatis menghapus atau mengganti judul tanpa keputusan pemilik data.

Tes opt-in memakai `REMINDER_TEST_DATABASE_URL` pada **database khusus sintetis**, bukan produksi:

```text
go test ./database -run '^TestReminderMigrationPostgres$' -count=1 -v
go test ./internal/httpserver -run '^TestReminderPersonalHTTPPostgres$' -count=1 -v
go test ./internal/modules/reminder -run '^TestReminderReplayClockPostgres$' -count=1 -v
```

Tes migrasi membangun enam langkah lama, mengisi data legacy, menerapkan langkah baru, memeriksa backfill/constraint/unique key/cascade serta Apply kedua no-op. Tes HTTP menggunakan router/middleware bearer dan PostgreSQL asli, menguji isolasi akun, concurrency/dedup, completion, pagination, tombstone, dan data finansial tidak berubah. Tanpa environment tersebut, tes dilewati; unit pass tidak berarti tes database sudah berjalan. Catat hasil aktual di PR, bukan menganggap checklist dokumen sebagai PASS.

## Adapter dan notifikasi: belum termasuk

Produksi Flutter masih `UnavailableReminderRepository`. Adapter HTTP/wiring perlu dibuat dan diuji terpisah sebelum `available=true`. Picker saat ini memakai zona perangkat; selaraskan dengan zona akun sebelum mengaktifkan penyimpanan produksi.

Menyimpan `due_at`/`lead_minutes` tidak menjadwalkan alarm. Belum ada scheduler, push, plugin notifikasi, izin Android/iOS, atau pembuktian background/foreground/aplikasi ditutup. Pembatalan notifikasi saat complete/delete/logout dan pergantian akun merupakan pekerjaan integrasi perangkat, bukan efek yang boleh diklaim dari respons API ini.
