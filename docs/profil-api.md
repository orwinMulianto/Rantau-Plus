# Profil dasar — kandidat kontrak backend B5

## Status dan batas

Kandidat review di branch `feat/profil-api`, termasuk adapter dan form Flutter profil dasar, diselaraskan dengan develop `a08b3f219cb630e0f2d6c7fb3812e19e6e925be2`. Migrasi `000008_account_profile` direservasi melalui Issue #40 dan mengikuti pengingat `000007_reminders_api` yang sudah merged. Persetujuan kontrak Orwin dan deployment tetap gate terpisah. Tidak termasuk hapus akun, WhatsApp, avatar, preferensi, atau notifikasi perangkat.

**Urutan pemasangan:** terapkan migrasi terdaftar sebelum menjalankan API versi ini, karena autentikasi baru membaca `users.city`. Nomor 000007 milik B4 tidak digunakan ulang. Database proyek/production belum dimigrasikan; hasil tes disposable bukan izin deployment.

## Kontrak kandidat

- `GET /api/v1/auth/me`: respons Account lama tetap ada, ditambah `city` string. Akun lama menerima string kosong setelah backfill.
- `PATCH /api/v1/auth/profile`: bearer wajib, JSON object partial berisi setidaknya satu dari `name`, `city`, `timezone`.
- Nama dan kota: string di-trim, 1–100 karakter Unicode, tanpa karakter kontrol. Kota lama boleh kosong sampai pertama kali diisi; PATCH tidak menghapus kota dengan null/string kosong.
- Zona waktu: nama IANA yang tersedia, misalnya `Asia/Jakarta`, `Asia/Makassar`, `Asia/Jayapura`, atau `UTC`. Tidak menerima `Local`, file zona OS tanpa namespace, atau offset seperti `+07:00`. Pemilihan zona tidak dibatasi Indonesia.
- Body maksimum 4096 byte. Unknown key, key duplikat, null/non-string, variasi kapital key, dan trailing payload ditolak sebelum limiter/penulisan profil.
- Identitas akun hanya dari sesi. `user_id`, email, password dan currency tidak dapat diubah melalui endpoint ini.
- Pembatasan update: 10 request valid per menit per akun, dibagi semua sesi akun tersebut. Input invalid tidak menggunakan kuota update. Respons mengikuti error auth untuk sesi/limiter/storage.
- Tidak mengubah token, password atau sesi; tidak menulis ulang tanggal/transaksi finansial.

Contoh request:

```http
PATCH /api/v1/auth/profile
Authorization: Bearer <access>
Content-Type: application/json

{"name":"Tony","city":"Surabaya","timezone":"Asia/Makassar"}
```

Sukses 200 `{"data":{...Account terbaru...}}`, termasuk id, name, email, city, timezone, currency, email_verified_at. Tidak membungkus sebagai `data.profile`. Seluruh respons route memakai `Cache-Control: no-store`.

Kesalahan: `400 INVALID_PROFILE`, `415 INVALID_PROFILE` untuk tipe media salah, serta kode auth existing `401 INVALID_SESSION`, `429 RATE_LIMITED`, dan `500 AUTH_ERROR` sesuai pemetaan server. Jangan mengandalkan teks pesan untuk kontrak client.

## Konkurensi dan waktu

UPDATE atomik hanya mengganti field yang dikirim. Dua PATCH field berbeda tidak saling menimpa dengan snapshot formulir lama; dua PATCH field sama tetap last-write-wins, bukan versioned editing. Retry perubahan profil menyetel nilai yang sama, tetapi masih memakai kuota dan memperbarui updated_at.

Setelah mengganti zona waktu, request berikutnya termasuk sesi lain membaca zona baru melalui JOIN user/sesi. Ini dapat mengubah tanggal "hari ini", pengeluaran hari ini dan batas periode yang ditampilkan. Histori DATE dan waktu UTC yang tersimpan tidak ditulis ulang. Zona waktu perangkat bukan otoritas backend. Form Flutter menjelaskan dampak zona; setelah penyimpanan, workspace memperbarui nama dan meminta ulang ringkasan serta tanggal Plans dari Go.

## Skema dan migrasi

City ditambahkan melalui migrasi baru, bukan menambah field pada entity User yang dipakai migrasi awal. Legacy city backfill `''`, constraint panjang maksimum 100. Nama/email/password/financial rows lama tidak ditulis ulang. Enam implementasi migrasi lama dipertahankan.

Reservasi nomor telah dibaca balik pada Issue #40; PR adalah sarana review kontrak auth bersama Orwin, bukan persetujuan merge. Runner memuat enam langkah lama, pengingat 000007, lalu profil 000008. Tes pengingat tetap memeriksa posisi langkah 000007 setelah enam langkah lama; tes upgrade enam langkah sekarang mengharapkan kedua versi 000007 dan 000008. Tes profil memeriksa upgrade skema tujuh langkah ke langkah 000008 dan Apply kedua no-op. Implementasi migrasi lama tidak ditulis ulang.

## Verifikasi

Tes offline: parser exact-key/duplikat/null/Unicode/zona, route wajib sesi, invalid body tidak mencapai repository, dan SQL DDL dry-run. Dry-run bukan bukti migrasi nyata.

Tes PostgreSQL opt-in `TestProfilePersonalHTTPPostgres` menggunakan `PROFILE_TEST_DATABASE_URL`, helper schema isolasi dan server HTTP loopback. Mencakup sesi asli sintetis, no-write invalid, per-account limiter, GET lintas sesi, concurrent partial update, penolakan sesi expired/revoked dan snapshot tabel terlindungi dengan data finansial terisi. `TestProfileMigrationPostgres` memeriksa upgrade tujuh langkah yang sudah mencakup pengingat, backfill kota, constraint Unicode/null, dan Apply kedua no-op. Tes pengingat memeriksa upgrade dari enam langkah melalui 000007 dan 000008. `TestProfileTimezoneFinancialHTTPPostgres` menjalankan PATCH profil lalu GET ringkasan pada jam terkontrol di batas hari, tanpa mengubah histori DATE. DB proyek atau `.env` tidak digunakan. Tanpa opt-in database, tes ini SKIP, bukan PASS integrasi.

Dari backend:

```text
go test ./internal/modules/auth -run '^TestProfile' -count=1
go test ./database -run '^TestProfile' -count=1
go test ./...
go build ./...
go vet ./...
```

Dengan `PROFILE_TEST_DATABASE_URL` hanya untuk DB disposable, jalankan `go test ./database ./internal/modules/auth ./internal/modules/finance -run '^TestProfile' -count=1 -v`. Lifecycle autentikasi lama memakai opt-in `AUTH_TEST_DATABASE_URL`; jangan memakai database akun nyata untuk tes. Hasil eksekusi aktual dicatat terpisah dalam receipt lokal/PR, bukan disimpulkan dari daftar tes di dokumen ini.

## Frontend

`AuthFrontendApp` memasang `HttpAccountRepository` dengan `RantauApi` sesi yang sama. Adapter memetakan Account langsung dari `data` dan hanya mengirim field PATCH yang diminta. Form mengirim hanya perubahan nama, kota, atau zona; perubahan nama saja tetap dapat disimpan oleh akun lama yang kotanya kosong. Kegagalan API mempertahankan draft, dan penyimpanan berjalan mencegah pengiriman ganda. `ReadOnlyAccountRepository` tetap tersedia untuk pemanggil lama; demo tidak menjadi akun editable.

Kemampuan phone, avatar, dan preferensi terpisah dari `editable`: adapter HTTP menolaknya, field telepon dan switch preferensi tidak menjadi aktif hanya karena profil dasar dapat disimpan. Tidak ada penyimpanan palsu ke fixture.

Tes Flutter: `flutter test --no-pub test/profile_form_test.dart test/http_account_repository_test.dart test/profile_production_wiring_test.dart`. Tes wiring memakai root produksi dengan HTTP tiruan; ini berbeda dari tes adapter lintas proses yang benar-benar menggunakan Go dan PostgreSQL.

`TestProfileFlutterAdapterPostgres` bersifat opt-in: set `PROFILE_FLUTTER_ACCEPTANCE=true`, `PROFILE_TEST_DATABASE_URL` untuk database disposable dan `FLUTTER_PROFILE_TEST_BIN` ke executable Flutter absolut yang sudah terpasang. Tes Go menyalakan HTTP loopback sementara, menjalankan `test/profile_live_backend_test.dart` dengan adapter Flutter asli, lalu membaca ulang profil di PostgreSQL. Kredensial sintetis hanya diberikan ke proses anak. Jalur ini mencakup login, load, PATCH, reload, input zona yang ditolak, dan logout; bukan tes visual/perangkat fisik atau deployment. Tanpa opt-in, tes lintas proses tersebut SKIP.

Full suite Flutter masih memiliki kegagalan tes auth/setup lama. Hasil baseline commit dan kandidat dibandingkan dalam receipt lokal; lulus tes profil terfokus bukan berarti seluruh suite aplikasi lulus. Penerimaan visual dan penggunaan di perangkat tetap memerlukan pemeriksaan terpisah.
