# Rantau+

Rantau+ membantu mahasiswa rantau memantau keuangan sampai periode pemasukan berikutnya. Workspace berisi aplikasi Flutter, API Go/Gin, PostgreSQL, dan AI Service Node.js.

| Komponen | Tanggung jawab |
| --- | --- |
| `mobile/lib/` | Antarmuka pengguna dan konsumsi API Go |
| `backend/internal/domain/finance/` | Saldo tersedia, Safe-to-Spend, Financial Runway, proyeksi saldo, dan status risiko |
| `backend/internal/integration/assistant/` | Klien dari API Go ke AI Service |
| `backend/database/` | Koneksi, model GORM, dan migrasi skema PostgreSQL |
| `ai-service/src/skills/finance/` | Skill penjelasan konsep keuangan Rantau+ |
| `ai-service/src/rag/` | Pencarian dokumen dan penyusunan jawaban dengan konteks |
| `ai-service/src/providers/` | Adapter model opsional untuk API Chat Completions |
| `ai-service/knowledge/` | Dokumen referensi untuk tiap skill |

## Struktur backend

Backend mengelompokkan kode per fitur dan memakai pola Controller–Service–Repository dari [go-gin-clean-starter](https://github.com/Caknoooo/go-gin-clean-starter/).

| Lokasi di `backend/` | Tanggung jawab |
| --- | --- |
| `cmd/api/` dan `internal/httpserver/` | Merangkai dependensi, menjalankan Gin, dan mendaftarkan route umum seperti `/healthz` dan `/readyz` |
| `internal/modules/finance/` | Financial Setup, dashboard pribadi, dan ringkasan demo. Perhitungan memakai `internal/domain/finance/`. |
| `internal/modules/assistant/` | Route, controller, dan service AI Companion. Service memvalidasi pesan dan memanggil klien di `internal/integration/assistant/`. |
| `internal/modules/auth/` | Route, service, repository, dan middleware untuk akun, sesi, dan pemulihan password. |
| `database/entities/` | Model GORM untuk tabel PostgreSQL. Nominal disimpan sebagai `int64` dalam rupiah bulat. |
| `database/postgres/` | Membuka koneksi GORM dengan driver PostgreSQL |
| `database/migration.go` dan `database/schema_steps.go` | Menjalankan `AutoMigrate` dan perubahan khusus PostgreSQL per versi lewat `cmd/migrate/` |

Controller membaca request dan mengirim respons JSON. Service mengatur alur fitur. Repository autentikasi menyimpan akun dan sesi di PostgreSQL.

## Autentikasi

Backend menyediakan pendaftaran dengan verifikasi email, login, pengelolaan sesi, ganti password, dan pemulihan akun. Panduan menjalankan SMTP lokal dan kontrak API untuk Flutter ada di [autentikasi-backend.md](docs/autentikasi-backend.md).

### Profil dasar personal

`GET /api/v1/auth/me` menambahkan `city`. `PATCH /api/v1/auth/profile` menerima perubahan parsial `name`, `city`, dan `timezone` dengan bearer token, validasi ketat, dan batas 10 update valid per menit per akun. Identitas berasal dari sesi; email, password, dan data finansial tidak dapat diubah lewat route ini. Terapkan migrasi `000008_account_profile` (reservasi Issue #40) sebelum menjalankan API; enam migrasi lama tidak ditulis ulang. Nomor 000007 tetap milik PR pengingat yang terpisah. Kontrak, dampak zona waktu, batas integrasi, dan tes ada di [profil-api.md](docs/profil-api.md). Flutter pada alur autentikasi menggunakan adapter HTTP profil untuk nama, kota, dan zona waktu; fitur hapus akun, WhatsApp, avatar, dan preferensi tetap tidak termasuk. Database proyek/production belum dimigrasikan.

## Jalankan AI Companion lokal

Dari root workspace, jalankan AI Service di terminal pertama dengan Node.js 22 atau lebih baru. `npm start` membaca `ai-service/.env`. Variabel lingkungan proses memiliki prioritas.

```powershell
Set-Location ai-service
if (!(Test-Path .env)) { Copy-Item .env.example .env }
ollama list
npm start
```

Template memakai Ollama lokal dan `qwen3.5:9b`. Pasang model lewat `ollama pull qwen3.5:9b` atau isi `AI_LLM_MODEL` dengan tag model yang mendukung tool calling dari `ollama list`. Untuk provider eksternal, isi endpoint HTTPS Chat Completions, nama model, dan kunci provider di AI Service. Jika `AI_COMPANION_ENABLED=true`, model yang dipilih menerima isi pesan dan konteks percakapan sesi.

Jalankan API di terminal kedua dengan Go 1.25 atau lebih baru. Go membaca environment proses. Untuk chat personal, siapkan database dan autentikasi sesuai panduan SMTP lokal di atas. Jika pengaturan sudah ada di `backend/.env`, blok PowerShell berikut memuat nilai sederhana `NAMA=nilai` dari file tersebut ke terminal ini.

```powershell
Set-Location backend
if (Test-Path .env) {
  Get-Content .env | ForEach-Object {
    if ($_ -match '^\s*([A-Z][A-Z0-9_]*)=(.*)$') {
      [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2].Trim(), 'Process')
    }
  }
}
$env:RANTAU_DEMO = 'true'
$env:AI_SERVICE_URL = 'http://127.0.0.1:8081'
go run ./cmd/api
```

Jalankan contoh permintaan melalui Go.

```powershell
Invoke-RestMethod -Method Post `
  -Uri 'http://127.0.0.1:8080/api/v1/demo/assistant/chat' `
  -ContentType 'application/json' `
  -Body '{"skill":"finance","message":"Apa itu Safe-to-Spend?"}' |
  ConvertTo-Json -Depth 6
```

AI Service mencari cuplikan dokumen berdasarkan kata dalam pertanyaan. Respons memuat sumber yang diambil. Nilai `mode` adalah `retrieval` ketika jawaban menampilkan cuplikan, `rag` ketika model menghasilkan jawaban dengan konteks dokumen, atau `no_context` jika topik belum ditemukan.

Untuk menguji percakapan tanpa Flutter, login dengan akun uji terverifikasi di terminal lain, lalu panggil endpoint chat.

```powershell
$akun = Get-Credential -Message 'Masukkan email dan password akun uji'
$login = Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:8080/api/v1/auth/login' `
  -ContentType 'application/json' -Body (@{email=$akun.UserName; password=$akun.GetNetworkCredential().Password} | ConvertTo-Json)
$headers = @{ Authorization = "Bearer $($login.data.access_token)" }
$chat = 'http://127.0.0.1:8080/api/v1/assistant/chat'
Invoke-RestMethod -Method Post -Uri $chat -Headers $headers -ContentType 'application/json' `
  -Body '{"message":"Aku mau beli kado 50k. Kalau makan 25k juga masih cukup?"}' |
  ConvertTo-Json -Depth 8
```

Go menyimpan hingga empat pasangan pesan dan jawaban dalam memori per sesi login. Riwayat kedaluwarsa setelah 30 menit tanpa percakapan berhasil, dan hilang saat proses Go dimulai ulang. Untuk pertanyaan finansial, Go membaca akun dari sesi dan mengembalikan hasil Financial Engine dalam `data.financial` atau `data.simulation`. Pertanyaan curhat atau ide kado dapat menghasilkan `mode: conversation` dengan teks di `data.answer`.

Untuk pencarian tempat makan, aktifkan Places API (New) di proyek Google dan isi `GOOGLE_PLACES_API_KEY` pada environment backend. Kirim contoh `{"message":"Cari tempat makan dekat Kampus B UNAIR"}`, atau sertakan `"location":{"latitude":-7.27,"longitude":112.76}` setelah pengguna membagikan lokasi. Go memakai Text Search untuk area dan Nearby Search untuk koordinat. Respons `data.places` memuat kartu hasil dengan tautan Maps, kisaran harga dan status buka jika tersedia. Tampilkan atribusi Google Maps dan atribusi tambahan dari hasil pencarian. Saat lokasi belum tersedia respons dapat berisi `needs_location`, dan jika layanan Places belum aktif respons berisi `places_unavailable`.

## Rekomendasi Makan — API personal

`GET /api/v1/food/recommendations?lat=-7.27&lng=112.76&radius=2000&budget=15000`
memerlukan bearer token akun terverifikasi. Endpoint ini memakai Google Places langsung dari Go,
tidak memerlukan AI Service atau Financial Setup, dan tidak membaca/mengubah saldo, transaksi,
atau kewajiban. Kunci `GOOGLE_PLACES_API_KEY` tetap hanya di environment backend. Konfigurasi
autentikasi/database tetap diperlukan untuk sesi dan pembatasan frekuensi.

Layar Rekomendasi Makan di Flutter memakai endpoint ini saat pengguna mengizinkan lokasi
(radius 2.000 meter, dengan anggaran). Karena endpoint tidak menerima area teks atau kata kunci,
pencarian dengan area manual masih lewat chat Companion dan memakai kuota chat.

| Parameter | Aturan |
| --- | --- |
| `lat`, `lng` | Wajib tepat satu masing-masing; angka finite, −90..90 dan −180..180; nol sah |
| `radius` | Opsional; default 2.000 meter; integer 500..5.000 |
| `budget` | Opsional; rupiah bulat positif sampai `9223372036854775807`; tanpa pemisah ribuan, pecahan, atau notasi ilmiah |

Parameter tidak dikenal, ganda, kosong saat dikirim, atau encoding query rusak ditolak. Endpoint
tidak menerima `user_id`, `limit`, area teks, atau saldo dari klien. Query divalidasi sebelum
menggunakan kuota/provider. Ada batas **10 pencarian/menit/akun**, dibagi antar-sesi akun yang
sama dan terpisah dari kuota chat. Setiap pencarian yang lolos guard meminta maksimal lima
kandidat terdekat melalui satu panggilan Nearby Search; tidak ada retry atau pengisian ulang
hasil setelah penyaringan. Pembatas ini **bukan plafon biaya bulanan Google**.

Respons sukses berbentuk `{"data":{"items":[],"query":{"latitude":-7.27,"longitude":112.76,
"radius_m":2000,"budget":15000},"source":{"id":"google_maps","title":"Google Maps"},
"notice":"Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan."}}`.
`items` tetap array kosong jika tidak ada hasil. `query.budget` adalah `null` jika budget absen.
Setiap item menyertakan `name`, `address`, `maps_url`, `open_now`, `price_level`, `price_range`,
`attributions`, dan `budget_status`; nilai opsional tidak direka. `price_range` memakai bentuk
Money Google (`currencyCode`, `units` string, `nanos`), bukan harga per porsi/menu.

- Tanpa budget: `not_filtered`, urutan provider dipertahankan.
- Harga awal IDR valid sampai budget: `potential_match`; bukan jaminan menu bisa dibeli.
- Harga awal IDR valid di atas budget: disaring keluar. Perbandingan units/nanos exact, tanpa float.
- Harga tidak ada, non-IDR, negatif, nanos tidak valid, atau rentang terbalik: `unknown`, tetap
  ditampilkan setelah kandidat `potential_match`, dengan urutan stabil di tiap kelompok.
- Tidak menaksir harga dari `price_level`, mengonversi mata uang, atau mengklaim daftar lengkap.

Semua respons route memakai `Cache-Control: no-store`. Error mengikuti envelope `error.code/message`:
`400 INVALID_FOOD_QUERY`, `401 INVALID_SESSION`, `429 RATE_LIMITED`, `503 FOOD_UNAVAILABLE`
(Places belum dikonfigurasi), `502 FOOD_PROVIDER_ERROR` (upstream gagal/respons rusak),
`504 FOOD_TIMEOUT`, `408 FOOD_CANCELLED`, dan `500 FOOD_ERROR` (kegagalan internal/limiter,
tanpa memanggil provider). Tidak mengembalikan key atau body error mentah provider. Batas waktu
provider enam detik; pembatalan tidak di-retry. Error 429 menyertakan petunjuk `Retry-After`.

Frontend wajib menampilkan atribusi Google Maps dan `attributions` pihak ketiga dari hasil,
menautkan `maps_url`, serta membedakan `unknown` dari kecocokan anggaran. Metadata `source`
bukan pengganti tampilan atribusi sesuai ketentuan Google. Layar Flutter belum disambungkan.
GET membawa koordinat pada URL: hindari merekam query lokasi/token di access log proxy atau
alat analytics; `no-store` tidak menghapus log infrastruktur. Jangan mengirim API key melalui URL.

Tes offline modul: dari `backend`, jalankan `go test ./internal/modules/food ./internal/httpserver -count=1`.
Tes opt-in `TestFoodPersonalHTTPPostgres` memakai `FOOD_TEST_DATABASE_URL` yang menunjuk database
PostgreSQL khusus tes: `go test ./internal/httpserver -run '^TestFoodPersonalHTTPPostgres$' -count=1 -v`.
Tes membuat/menghapus schema unik, memakai sesi bearer sintetis dengan auth/limiter asli,
router HTTP loopback dan provider Google palsu, serta membandingkan baris finansial/user/sesi.
Jangan gunakan database produksi. Tanpa variabel itu tes integrasi dilewati; passing tes offline
bukan bukti integrasi PostgreSQL, kualitas hasil Google nyata, login UI, atau penerimaan Flutter.
Kontrak B2 ini disiapkan untuk review tim melalui PR, bukan bukti persetujuan Orwin.

## AI Companion di Flutter

Ketuk tombol Companion di Beranda untuk membuka chat. Masuk dengan akun Rantau+ dan simpan Financial Setup untuk mencoba pertanyaan personal seperti “Berapa Safe-to-Spend saya?” dan “Kalau beli barang Rp300 ribu, uangku masih cukup?”

Flutter mengirim pesan ke `POST /api/v1/assistant/chat` memakai bearer token. Go mengambil ringkasan periode aktif milik akun tersebut dan menghitung simulasi satu kali belanja. Hasilnya memuat dana tersedia, batas harian, proyeksi saldo, dan saran tindakan. Simulasi tidak mencatat pengeluaran.

AI Service memilih fungsi yang diperlukan. Go memvalidasi argumen dan menyediakan hasil untuk ringkasan, simulasi, rekap pengeluaran, pencarian tempat makan, atau panduan bersumber. Pertanyaan anggaran dasar tetap tersedia melalui aturan lokal saat model offline. Gunakan database dan migrasi yang sama dengan Financial Setup.

## Dashboard Flutter

Aplikasi dibuka dengan splash, lalu layar sambutan dengan pilihan **Mulai** (daftar) atau **Masuk**. Pendaftaran memakai satu form (nama, email, kata sandi, konfirmasi, persetujuan). Setelah itu pengguna memasukkan kode verifikasi 6 digit dari email, lalu langsung masuk. Lupa kata sandi juga memakai kode 6 digit dari email. Kode berlaku 15 menit; aturan dan batas percobaannya ada di [autentikasi-backend.md](docs/autentikasi-backend.md). Jika akun belum punya periode aktif, pengguna diarahkan ke Financial Setup empat langkah (saldo awal, periode, kewajiban dan dana cadangan, ringkasan) sebelum masuk ke Beranda.

Jika **Ingat saya** dicentang, refresh token disimpan di Keychain (iOS) atau Keystore (Android) lewat `flutter_secure_storage`, lalu sesi dipulihkan saat aplikasi dibuka lagi. Access token hanya disimpan di memori. Jika tidak dicentang, sesi berakhir saat aplikasi ditutup. **Keluar** di tab Profil mencabut sesi di server dan menghapus token dari perangkat.

Setelah masuk, navigasi bawah berisi Beranda, Transaksi, tombol **Catat**, Rencana, dan Profil. **Transaksi** menampilkan riwayat dengan pencarian dan filter; tiap transaksi bisa dilihat, diubah, atau dihapus. **Catat** membuka form pemasukan atau pengeluaran. **Rencana** berisi tagihan (tambah, **Tandai Lunas**, hapus) dan pengingat (tambah, tandai selesai, hapus) lewat `/api/v1/reminders`. **Profil** menampilkan nama dan email, Edit Profil, Pengaturan, dan Keluar.

Pilih **Financial Setup** di Beranda. Isi saldo awal, tanggal pemasukan berikutnya, dana cadangan, dan kewajiban utama. Pilih **Lihat pratinjau** untuk memeriksa dana tersedia dan batas harian, lalu **Simpan pengaturan** untuk kembali ke Beranda. Pengaturan disimpan di PostgreSQL.

Tema mengikuti token warna dan tipografi Figma. Font Plus Jakarta Sans (lisensi OFL, `mobile/assets/fonts/OFL.txt`) serta logo dan maskot ada di `mobile/assets/`.

Aktifkan autentikasi dengan [panduan SMTP lokal](docs/autentikasi-backend.md) dan terapkan seluruh migrasi terdaftar lewat `go run ./cmd/migrate`, termasuk `000007_reminders_api` dan `000008_account_profile`. API pribadi memakai bearer token.

| Endpoint | Kegunaan |
| --- | --- |
| `GET /api/v1/finance/setup` | Mengambil tanggal hari ini menurut zona waktu akun dan pengaturan periode aktif |
| `POST /api/v1/finance/setup/preview` | Menghitung dampak perubahan pengaturan tanpa menulis ke database |
| `PUT /api/v1/finance/setup` | Menyimpan periode dan daftar kewajiban setup dalam satu transaksi database |
| `GET /api/v1/finance/summary` | Mengambil ringkasan periode aktif untuk dashboard pribadi |
| `GET /api/v1/finance/runway` | Data layar Detail Runway: ringkasan, selisih runway, dan pengeluaran per hari |
| `GET /api/v1/finance/categories` | Daftar kategori bawaan dan milik pengguna: pengeluaran dulu, "Lainnya" di akhir tiap jenis |
| `GET /api/v1/finance/transactions` | Riwayat periode aktif, terbaru di atas, 50 per halaman. Parameter: `type`, `category_id`, `q`, `page` |
| `POST /api/v1/finance/transactions` | Mencatat transaksi dan mengembalikan transaksi beserta ringkasan terbaru (`201`) |
| `PATCH /api/v1/finance/transactions/:id` | Mengubah field yang dikirim saja, lalu mengembalikan transaksi beserta ringkasan terbaru |
| `DELETE /api/v1/finance/transactions/:id` | Menghapus transaksi dan mengembalikan `summary` terbaru |

Ringkasan memuat batas harian yang dikunci sejak awal hari: `daily_limit`, `spent_today` (tanpa pelunasan kewajiban), dan `remaining_today` (negatif jika batas terlampaui). `safe_to_spend_daily` tetap dihitung ulang setelah setiap transaksi.

Isi `POST /transactions` adalah `type` (`INCOME` atau `EXPENSE`), `amount` (rupiah bulat > 0), `category_id`, `date` (opsional, default hari ini, tidak boleh sebelum awal periode atau di masa depan), dan `note` (opsional, maksimal 200 karakter). Tanpa periode aktif, API membalas `409 SETUP_REQUIRED`. Setiap transaksi punya `title` (catatan, atau nama kategori jika catatan kosong) dan `obligation_payment`. Pencarian `q` mencocokkan catatan dan nama kategori, serta nominal persis jika berupa angka seperti `25.000` atau `Rp25.000`.

`PATCH` menerima field yang sama dengan `POST`. Field yang tidak dikirim tetap, dan `note` bernilai `null` atau `""` menghapus catatan. Saat mengganti `type`, kirim juga `category_id` yang sesuai. Hanya transaksi periode aktif yang dapat diubah atau dihapus (`409 PERIOD_CLOSED`). Transaksi pelunasan tagihan (`obligation_payment: true`) tidak dapat dihapus, dan hanya catatannya yang dapat diubah (`409 OBLIGATION_PAYMENT`). ID yang tidak ada atau milik pengguna lain dibalas `404 TRANSACTION_NOT_FOUND`.

### Pengingat personal

API pengingat memakai sesi akun tanpa Financial Setup atau AI: `GET`/`POST /api/v1/reminders`,
`POST /api/v1/reminders/:id/complete`, dan `DELETE /api/v1/reminders/:id` (204 tanpa body).
Create memerlukan UUID `Idempotency-Key`; key yang sama dan payload yang sama tidak membuat
duplikat. Penghapusan berupa soft-delete agar retry lama tidak menghidupkan data kembali.
Daftar memakai keyset pagination; adapter harus mengambil semua halaman sesuai kebutuhan UI.
Kontrak waktu, kategori, lead time, isolasi akun, migrasi, error, dan tes opt-in
`REMINDER_TEST_DATABASE_URL` ada di [panduan API pengingat](docs/reminders-api.md).

Flutter menjadwalkan notifikasi lokal lewat `flutter_local_notifications`, tanpa push dari server.
Notifikasi muncul sesuai pilihan **Ingatkan** sebelum jatuh tempo. Jika jeda itu sudah lewat,
notifikasi muncul tepat saat jatuh tempo. Pengingat yang selesai atau sudah lewat tidak dijadwalkan,
dan hanya 50 yang terdekat yang dijadwalkan (iOS membatasi 64). Jadwal diganti seluruhnya
setiap kali aplikasi masuk ke Beranda dan setiap kali tab Rencana memuat pengingat, lalu
dibatalkan saat **Keluar**. Izin notifikasi diminta saat pertama kali menyimpan pengingat.
Android memakai mode tidak persis (`inexactAllowWhileIdle`), jadi notifikasi bisa bergeser
beberapa menit, tetapi tidak perlu izin alarm tepat waktu. Pengaturan platform sudah ada di repo:
desugaring di `android/app/build.gradle.kts`, boot receiver di `AndroidManifest.xml` agar jadwal
bertahan setelah perangkat dinyalakan ulang, dan delegate notifikasi di `ios/Runner/AppDelegate.swift`.
Toggle notifikasi di Pengaturan masih pratinjau dan belum memengaruhi jadwal ini.

### Detail Runway

`GET /api/v1/finance/runway` memakai bearer token dan periode aktif akun. Respons `{"data": ...}` berisi:

| Field | Isi |
| --- | --- |
| `summary` | Ringkasan yang sama dengan `GET /finance/summary` |
| `runway_gap_days` | Runway dikurangi sisa hari, dihitung tanpa pembulatan antara. Negatif berarti dana diperkirakan habis sebelum pemasukan. `null` jika belum ada pengeluaran |
| `daily_spending` | Satu baris per hari berjalan, dari awal periode sampai hari ini: `date`, `amount` (semua pengeluaran hari itu, termasuk pelunasan tagihan), dan `obligation_amount` (bagian pelunasan tagihan). Hari tanpa pengeluaran bernilai 0 |

Jumlah `amount` selalu sama dengan `summary.expenses`, karena ringkasan dan data harian dibaca dalam satu snapshot. Dengan data demo, `runway_gap_days` bernilai −3,75 (runway 16,25 hari, sisa 20 hari). Tanpa periode aktif, API membalas `409 SETUP_REQUIRED`. Kegagalan internal dibalas `500 RUNWAY_ERROR`. Endpoint ini hanya membaca data. Tes PostgreSQL-nya: `go test ./internal/modules/finance -run '^TestRunwayPersonalAPI$' -count=1 -v` dengan `FINANCE_TEST_DATABASE_URL`.

### Simulasi Hemat personal

`POST /api/v1/finance/simulations/daily-spending` memakai bearer token dan periode aktif akun. Kirim satu objek JSON dengan tepat satu field `daily_spending`: angka rupiah bulat positif dalam rentang `int64`, bukan string. Body maksimal 4.096 byte; field lain, field ganda, dan JSON lanjutan ditolak.

```powershell
# $headers berisi bearer token hasil login seperti contoh di atas.
Invoke-RestMethod -Method Post `
  -Uri 'http://127.0.0.1:8080/api/v1/finance/simulations/daily-spending' `
  -Headers $headers -ContentType 'application/json' `
  -Body '{"daily_spending":65000}' |
  ConvertTo-Json -Depth 6
```

Respons sukses `200` dibungkus `{"data": ...}` dengan field:

| Field | Isi |
| --- | --- |
| `currency`, `available_funds` | Mata uang dan dana tersedia dari ringkasan akun |
| `daily_spending`, `remaining_days` | Anggaran yang disimulasikan dan sisa hari menuju pemasukan |
| `current_runway_days`, `current_runway_gap_days` | Runway historis dan selisihnya terhadap sisa hari; keduanya `null` jika belum ada pengeluaran |
| `simulated_runway_days`, `simulated_runway_gap_days` | `max(dana tersedia, 0) / daily_spending`, serta selisih runway simulasi terhadap sisa hari |
| `enough_until_next_income` | Apakah dana mencukupi rencana belanja selama sisa hari; diperiksa tanpa pembulatan desimal |

Selisih positif berarti surplus hari, negatif berarti dana diperkirakan habis lebih awal. Contoh dengan dana Rp1.300.000, sisa 20 hari, dan runway historis 16,25 hari: anggaran Rp65.000/hari menghasilkan runway simulasi 20 hari, selisih 0, dan `enough_until_next_income: true`. Dana nol/defisit tetap ditampilkan dengan nominal aslinya, tetapi runway simulasi nol dan kecukupan `false`.

Backend hanya membaca identitas dan zona waktu dari sesi, lalu memakai `SummaryForAccount` serta Financial Engine; klien tidak mengirim saldo atau ID akun. Pembaca ringkasan tersebut mengambil periode dan total pada satu snapshot transaksi baca-saja `REPEATABLE READ`: jika Financial Setup berubah di tengah pembacaan, hasil tetap berasal dari kondisi awal yang utuh, bukan campuran lama/baru. Request berikutnya dapat melihat perubahan yang sudah commit. Simulasi **tidak mencatat transaksi, mengubah saldo, atau menyimpan anggaran**. Respons memakai `Cache-Control: no-store`.

Error berbentuk `{"error":{"code":"...","message":"..."}}`: `400 INVALID_SIMULATION` untuk input tidak valid (termasuk Content-Type bukan JSON), `401 INVALID_SESSION` untuk sesi hilang/kedaluwarsa/dicabut, `409 SETUP_REQUIRED` tanpa periode aktif, dan `500 SIMULATION_ERROR` untuk kegagalan internal tanpa detail privat. Endpoint aktif bersama route keuangan personal lain; perlu konfigurasi autentikasi/database seperti panduan di atas. Tidak ada migrasi baru atau kebutuhan LLM untuk simulasi ini.

Untuk tes HTTP personal dengan PostgreSQL sintetis, isi `FINANCE_TEST_DATABASE_URL` dengan database khusus tes lalu jalankan `go test ./internal/modules/finance -run '^TestDailySpendingPersonalAPI$' -count=1 -v`. Tes membuat dan menghapus schema terisolasi, memakai sesi bearer sintetis yang diverifikasi middleware auth asli, serta membandingkan isi tabel sebelum/sesudah simulasi. Jangan menunjuk database produksi. Tes tidak mencakup layar Flutter.

Tes tambahan memakai `go test ./internal/modules/finance -run 'TestSummaryKeepsSnapshotAcrossSetupChange|TestDailySpendingCalendarBoundaries|TestUserTodayFallsBackToJakarta' -count=1 -v` dengan database tes yang sama. Tes snapshot memaksa Financial Setup baru commit lewat koneksi terpisah setelah query periode, sebelum query total, tanpa mengandalkan sleep. Tes kalender memakai jam tetap melalui endpoint dengan middleware auth asli: sebelum/tepat tengah malam zona akun, perbedaan hari pada waktu UTC yang sama, dan `409 SETUP_REQUIRED` ketika tanggal pemasukan dimulai. Clock produksi tetap `time.Now`; hanya fixture tes yang menyuntikkan waktu.

### Tagihan

| Endpoint | Kegunaan |
| --- | --- |
| `GET /api/v1/finance/obligations?status=PENDING\|PAID` | Semua tagihan belum lunas (urut jatuh tempo) dan tagihan yang dilunasi di periode aktif, beserta `total_pending` |
| `POST /api/v1/finance/obligations` | Menambah tagihan: `name`, `amount`, `due_date`, `note` (opsional), `frequency` (`WEEKLY`, `MONTHLY`, atau kosong) (`201`) |
| `PATCH /api/v1/finance/obligations/:id` | Mengubah tagihan yang belum lunas, hanya field yang dikirim. `null` menghapus `note` atau `frequency` |
| `DELETE /api/v1/finance/obligations/:id` | Menghapus tagihan. Transaksi pelunasannya tetap ada di riwayat |
| `POST /api/v1/finance/obligations/:id/pay` | Tandai Lunas |

Tandai Lunas berjalan dalam satu transaksi database. Langkahnya: mencatat pengeluaran kategori "Tagihan" senilai tagihan dengan tanggal hari ini, mengisi `status`, `paid_at`, dan `paid_transaction_id`, lalu membuat tagihan berikutnya jika tagihan berulang (+7 hari, atau +1 bulan dengan tanggal yang melewati akhir bulan menjadi hari terakhir). Respons berisi `obligation`, `transaction`, `next`, dan `summary`.

- Tagihan yang sudah lunas tidak dapat diubah atau dilunasi lagi (`409 OBLIGATION_PAID`).
- Tandai Lunas butuh periode aktif (`409 SETUP_REQUIRED`).
- Jatuh tempo maksimal satu tahun dari hari ini. Tagihan yang jatuh tempo setelah tanggal pemasukan berikutnya belum mengurangi dana tersedia periode ini.
- Tagihan dari endpoint ini tidak terhapus oleh `PUT /finance/setup`. Kewajiban dari Financial Setup (`from_setup: true`) juga muncul di daftar dan dapat dilunasi, tetapi jatuh temponya tetap harus pada atau sebelum tanggal pemasukan berikutnya.

Jatuh tempo yang dikosongkan mengikuti tanggal pemasukan berikutnya. Perhitungan juga menyisihkan kewajiban tercatat lain yang belum dibayar dan jatuh tempo paling lambat pada tanggal itu.

Daftar `obligations` pada `PUT` menjadi daftar lengkap kewajiban setup yang belum dibayar, termasuk sisa dari periode sebelumnya. Jika belum ada periode aktif, `GET` mengembalikan `setup: null` dan kewajiban periode lama yang belum dibayar di `carry_over`. Kirim ulang `id` kewajiban itu untuk membawanya ke periode baru. Kewajiban yang tidak dikirim akan dihapus. Kewajiban yang dibawa tetap memakai jatuh temponya, meskipun tanggal itu sudah lewat.

Endpoint `GET /api/v1/demo/finance/summary` berjalan dengan data sintetis. Contoh ini menghasilkan Rp1.300.000 dana tersedia, Rp65.000 per hari Safe-to-Spend, serta 16,25 hari Financial Runway.

Aplikasi memakai Flutter **3.41.2** (Dart 3.11.0) persis, sesuai `environment.flutter` di `mobile/pubspec.yaml`. Versi lain akan ditolak `flutter pub get`. Pindah versi dengan `git -C <folder-sdk-flutter> checkout 3.41.2` atau fvm. CI membaca angka yang sama, jadi naikkan versi hanya lewat PR tersendiri.

Untuk menyiapkan platform Flutter sekali dari root proyek, jalankan `flutter create --empty --platforms=android,ios --project-name rantau_plus --org id.rantauplus mobile`. Jalankan `flutter pub get` dari `mobile/` setelahnya. `flutter_secure_storage` membutuhkan Android `minSdk` 24 atau lebih tinggi. Default Flutter terbaru sudah memenuhinya. Jika belum, ubah `minSdk` di `mobile/android/app/build.gradle.kts`. Manifest Android debug (`mobile/android/app/src/debug/AndroidManifest.xml`) sudah memuat `android:usesCleartextTraffic="true"` agar emulator dapat memanggil API HTTP lokal. Build release tetap memblokir HTTP tanpa enkripsi. Jalankan `flutter run` di emulator Android. Alamat backend dapat diatur melalui `--dart-define=API_BASE_URL=...`.

## Database PostgreSQL dan API Gin

Dari root repo, jalankan PostgreSQL lokal dengan Docker Compose. Setelah database siap, gunakan GORM untuk menerapkan migrasi berdasarkan model Go, lalu jalankan API Gin dengan koneksi yang sama.

```powershell
docker compose up -d --wait db
Set-Location backend
$env:DATABASE_URL = 'postgres://rantau:rantau_dev@127.0.0.1:5433/rantau_plus?sslmode=disable'
go run ./cmd/migrate
```

Jika migrasi berhasil, jalankan `go run ./cmd/api` di terminal yang sama.

Docker Compose memakai port host `5433` secara default. Jika memakai PostgreSQL yang sudah terpasang, buat database kosong `rantau_plus` dan isi `DATABASE_URL` dengan akun dan port server tersebut. API dan perintah migrasi membaca variabel lingkungan. Kredensial pada contoh khusus pengembangan lokal.

| Tabel | Isi |
| --- | --- |
| `users`, `refresh_tokens` | Akun, preferensi dasar, dan sesi |
| `auth_sessions`, `auth_email_jobs`, `auth_rate_limits` | Sesi aktif, antrean email autentikasi, dan batas percobaan |
| `financial_periods` | Saldo awal, dana cadangan, dan tanggal pemasukan berikutnya |
| `categories`, `transactions` | Kategori bawaan atau pribadi serta catatan pemasukan dan pengeluaran dalam rupiah bulat |
| `obligations` | Tagihan, jatuh tempo, dan transaksi pengeluaran yang terkait saat lunas |
| `reminders` | Pengingat dan status penyelesaian |
| `schema_migrations` | Riwayat versi migrasi yang sudah diterapkan |

Transaksi hanya dapat merujuk ke kategori bawaan atau kategori milik pengguna yang sama. Saat menyimpan transaksi, backend mengisi `category_is_shared` berdasarkan kategori di database. Tagihan lunas harus terhubung ke transaksi pengeluaran milik pengguna tersebut.

Periksa `http://127.0.0.1:8080/healthz` untuk status server dan `http://127.0.0.1:8080/readyz` untuk kesiapan database. Endpoint `/readyz` mengembalikan HTTP 200 saat PostgreSQL terhubung dan seluruh migrasi tersedia. API demo tetap dapat dipakai tanpa PostgreSQL dengan `RANTAU_DEMO=true`.

Perintah migrasi bisa dijalankan ulang dan membaca riwayat `schema_migrations` yang sudah ada. Jika kamu pernah memasang skema awal versi 000001 secara manual, gunakan `go run ./cmd/migrate -adopt-initial` untuk mencatat versi tersebut dan melanjutkan ke versi berikutnya.

## Pemeriksaan

Jalankan `npm test` dari `ai-service/`, `go test ./...` dan `go vet ./...` dari `backend/`, serta `flutter analyze` dan `flutter test` dari `mobile/`.

GitHub Actions (`.github/workflows/ci.yml`) menjalankan pemeriksaan otomatis pada setiap PR ke `develop` atau `main`, setiap merge ke kedua branch itu, dan saat dipicu manual dari tab Actions. Pemeriksaannya dibagi menjadi tiga job:

- **Backend Go**: `gofmt`, `go build ./...`, `go vet ./...`, `go test ./...`. Tes PostgreSQL di-skip karena CI tidak menyediakan database.
- **AI Service**: `npm test` dengan Node.js 22.
- **Flutter**: `flutter pub get`, `flutter analyze`, dan `flutter test` dengan versi Flutter dari `mobile/pubspec.yaml`. Tes live backend (`profile_live_backend_test.dart`) di-skip.

Jika job `gofmt` gagal, jalankan `gofmt -w <file>` pada file yang disebut di log. Di Windows, `gofmt -l` lokal menandai semua file karena checkout memakai akhir baris CRLF. Patokannya adalah hasil CI.

Untuk uji chat langsung dengan model lokal, jalankan AI Service dan gunakan database uji yang sudah dimigrasi. Tes berikut membuat akun dan periode sintetis dalam transaksi yang di-rollback.

```powershell
$env:COMPANION_TEST_DATABASE_URL = $env:DATABASE_URL
$env:COMPANION_TEST_AI_URL = 'http://127.0.0.1:8081'
go test ./internal/httpserver -run '^TestLiveCompanionPurchase$' -v -count=1
```
