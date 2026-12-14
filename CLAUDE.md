# CLAUDE.md — Rantau+

@AGENTS.md

## Ide dan tujuan

Rantau+ adalah aplikasi pendamping keuangan bagi mahasiswa rantau. Tujuannya membantu pengguna memantau keuangan sampai periode pemasukan berikutnya dengan menjawab tiga pertanyaan harian:

1. Berapa uang yang bisa dipakai?
2. Berapa batas belanja hari ini?
3. Apakah dana cukup sampai pemasukan berikutnya?

## Konsep inti

- **Periode finansial**: dimulai saat pengguna menyimpan Financial Setup dan berakhir pada tanggal pemasukan berikutnya.
- **Financial Engine** (Go) adalah satu-satunya sumber angka keuangan. AI hanya memilih fungsi dan menjelaskan hasilnya.
- **AI Companion** adalah maskot percakapan berbahasa Indonesia yang singkat dan hangat. Ia dapat merangkum keuangan, menyimulasikan belanja, merekap pengeluaran 7 hari, mencari tempat makan, menjelaskan konsep dari panduan bersumber, dan mendengarkan curhat tanpa mengakses data keuangan.
- Simulasi belanja tidak mencatat pengeluaran. AI tidak boleh mengaku sudah menyimpan transaksi.

### Aturan perhitungan (`backend/internal/domain/finance/`)

| Metrik | Rumus |
| --- | --- |
| Dana tersedia | saldo awal + pemasukan − pengeluaran − kewajiban belum dibayar − dana cadangan |
| Sisa hari | tanggal pemasukan berikutnya − hari ini, minimal 1 |
| Hari berjalan | dari awal periode sampai hari ini (inklusif), dibatasi sehari sebelum pemasukan berikutnya |
| Safe-to-Spend | max(dana tersedia, 0) / sisa hari |
| Pengeluaran hari ini (`spent_today`) | pengeluaran bertanggal hari ini, tanpa pelunasan kewajiban |
| Batas harian (`daily_limit`) | max(dana tersedia + pengeluaran hari ini, 0) / sisa hari (dikunci sejak awal hari) |
| Sisa hari ini (`remaining_today`) | batas harian − pengeluaran hari ini, boleh negatif |
| Rata-rata harian | pengeluaran / hari berjalan |
| Financial Runway | dana tersedia × hari berjalan / pengeluaran |
| Proyeksi saldo | dana tersedia − (pengeluaran × sisa hari / hari berjalan) |
| Coverage | Financial Runway / sisa hari |

Status risiko: `AMAN` (coverage ≥ 1), `WASPADA` (≥ 0,8), `BERISIKO` (< 0,8, atau dana tersedia ≤ 0), `BELUM_CUKUP_DATA` (belum ada pengeluaran dan dana tersedia > 0). Runway dan coverage bernilai `null` jika belum ada pengeluaran.

Contoh data demo yang harus tetap konsisten: dana tersedia Rp1.300.000, Safe-to-Spend Rp65.000/hari, runway 16,25 hari, pemasukan 20 hari lagi, status `WASPADA`.

## Arsitektur

```
Flutter (mobile/) ──HTTP──> API Go/Gin :8080 ──> PostgreSQL :5433
                                 │  ├──> Google Places API (New)
                                 │  └──> SMTP (email autentikasi)
                                 └──> AI Service Node.js :8081 ──> LLM Chat Completions (Ollama)
```

Flutter hanya berbicara dengan API Go. AI Service tidak mengakses database.

Alur chat personal: Go memvalidasi pesan, AI Service memilih maksimal satu fungsi (`financial_summary`, `simulate_purchase`, `spending_recap`, `find_food`, `lookup_guide`), lalu Go memvalidasi argumen dan menjalankannya. Pertanyaan anggaran dasar punya fallback aturan lokal saat model offline.

## Struktur

| Lokasi | Tanggung jawab |
| --- | --- |
| `backend/cmd/api/`, `backend/cmd/migrate/` | Entry point API dan migrasi |
| `backend/internal/httpserver/` | Router, `/healthz`, `/readyz` |
| `backend/internal/modules/{auth,finance,assistant,food,reminder}/` | Modul per fitur (Controller–Service–Repository) |
| `backend/internal/domain/finance/` | Perhitungan murni, tanpa HTTP atau database |
| `backend/internal/integration/{assistant,places,authmail}/` | Klien layanan eksternal |
| `backend/database/` | Entity GORM, koneksi, migrasi |
| `ai-service/src/skills/` | Companion (tool calling) dan skill finance |
| `ai-service/src/rag/`, `src/providers/`, `knowledge/` | Retrieval, adapter model, korpus |
| `mobile/lib/app/` | Gerbang sesi dan onboarding (`auth_frontend_app.dart`), aplikasi setelah masuk (`rantau_app.dart`), dan kerangka navigasi bawah (`finance_workspace.dart`) |
| `mobile/lib/core/` | Konfigurasi, jaringan, penyimpanan token, format, tema, widget bersama |
| `mobile/lib/features/` | `onboarding`, `auth`, `financial_setup`, `dashboard`, `transactions`, `plans`, `profile`, `food`, `ai_companion` (lapisan `data/` dan `presentation/`) |

## API

- `/api/v1/auth/*`: daftar, verifikasi email, login, refresh, sesi, password. Kontrak ada di `docs/autentikasi-backend.md`.
- `/api/v1/finance/setup` (GET, PUT), `/setup/preview` (POST), `/api/v1/finance/summary` (GET), `/api/v1/finance/runway` (GET), `/api/v1/finance/categories` (GET), `/api/v1/finance/transactions` (GET, POST), `/api/v1/finance/transactions/:id` (PATCH, DELETE), `/api/v1/finance/obligations` (GET, POST), `/obligations/:id` (PATCH, DELETE), `/obligations/:id/pay` (POST): perlu bearer token.
- `/api/v1/finance/simulations/daily-spending` (POST): perlu bearer token dan periode aktif; body `{"daily_spending":65000}` (rupiah bulat positif). Menggunakan ringkasan akun/zona waktu sesi dan fungsi domain Simulasi Hemat, tanpa mencatat transaksi atau menyimpan anggaran. Kontrak respons dan error ada di README.
- `/api/v1/assistant/chat` (POST): perlu bearer token.
- `/api/v1/demo/finance/summary` dan `/api/v1/demo/assistant/chat`: aktif jika `RANTAU_DEMO=true`.
- AI Service (internal): `/internal/v1/chat`, `/internal/v1/companion`.
- Bentuk respons: sukses `{"data": ...}`, gagal `{"error": {"code", "message"}}`. Pesan error berbahasa Indonesia.
- Route auth aktif jika `AUTH_SMTP_ADDR` diisi. Setup, summary, dan chat personal juga bergantung padanya.

## Perintah (PowerShell, dari root repo)

```powershell
docker compose --profile auth up -d --wait db mailpit   # Mailpit: http://127.0.0.1:8025

# Backend (Go 1.25+), membaca environment proses, bukan file .env
Set-Location backend
go run ./cmd/migrate
go run ./cmd/api
go test ./...
go vet ./...

# AI Service (Node.js 22+), membaca ai-service/.env
Set-Location ai-service
npm start
npm test

# Flutter
Set-Location mobile
flutter pub get
flutter test
flutter run
```

- Variabel lingkungan: lihat `backend/.env.example` dan `ai-service/.env.example`. Langkah lengkap ada di `README.md`.
- Folder platform Flutter belum ada di repo. Buat sekali dari root: `flutter create --empty --platforms=android,ios --project-name rantau_plus --org id.rantauplus mobile`.
- Emulator Android mengakses API lewat `10.0.2.2`; ganti dengan `--dart-define=API_BASE_URL=...`. HTTP lokal diizinkan lewat `usesCleartextTraffic` di manifest debug (sudah ada di repo).

## Konvensi

- Migrasi: tambahkan versi baru pada daftar di `database/migration.go` dengan isi di `database/schema_steps.go`. Versi terakhir `000008_account_profile`. Jangan ubah migrasi yang sudah diterapkan. Nomor migrasi dipesan lewat GitHub Issue.
- Zona waktu mengikuti akun, default `Asia/Jakarta`. Tanggal berformat `YYYY-MM-DD`.
- Financial Setup: tanggal pemasukan harus setelah hari ini, maksimal 50 kewajiban, jatuh tempo kosong mengikuti tanggal pemasukan.
- Riwayat chat disimpan di RAM per sesi: 4 pasang pesan, kedaluwarsa 30 menit.
- Data Google Places ditampilkan beserta atribusinya.
- Alur Git: `main` (rilis) ← `develop` (integrasi) ← `feat/<fitur>`. Buat branch dari `develop` terbaru dan ajukan PR ke `develop`. Ikuti `.github/pull_request_template.md`.

## Status dan prioritas

Diperbarui 14 Desember 2026. Periksa kode terbaru sebelum menganggap daftar ini masih berlaku.

Sudah ada:

- **Backend**: autentikasi (sesi, ganti kata sandi, keluar dari semua sesi, `PATCH /auth/profile`), Financial Setup, ringkasan dengan batas harian terkunci, runway (`GET /finance/runway`), transaksi dan kategori, tagihan dengan Tandai Lunas, Simulasi Hemat, rekomendasi makan (`GET /api/v1/food/recommendations`), pengingat (`/api/v1/reminders`), dan chat AI. Ada 8 migrasi, terakhir `000008_account_profile`.
- **Flutter** (`main.dart` → `AuthFrontendApp`): splash dan sambutan, masuk, daftar dan verifikasi, lupa kata sandi, Ingat saya, Financial Setup empat langkah, Beranda, detail batas harian dan Financial Runway, Simulasi Hemat, Transaksi dan Catat, Rencana (tagihan, serta pengingat dengan notifikasi lokal lewat `flutter_local_notifications`), Profil (edit, pengaturan, keluar), Rekomendasi Makan (lokasi perangkat lewat `GET /api/v1/food/recommendations`, area manual lewat chat), AI Companion, serta bahasa Indonesia dan Inggris.
- **CI**: Go (gofmt, build, vet, test), AI Service (`npm test`), dan Flutter (`analyze`, `test`) dengan versi dari `environment.flutter` di `mobile/pubspec.yaml` (3.41.2). CI tidak mem-build `Dockerfile`.
- **Deploy**: `Dockerfile` dan `render.yaml` untuk Render (Neon, Gemini, Brevo), panduan di `docs/deploy-render.md`. Image sudah lolos build lokal, tetapi belum di-deploy.

Prioritas berikutnya:

1. Deploy ke Render, lalu uji APK release (R8 bisa merusak plugin notifikasi atau secure storage) dan notifikasi di HP sungguhan. Cek `AUTH_TRUSTED_PROXIES` agar rate limit login tidak dibagi semua tester.
2. QA manual 14 kasus UI di build yang sudah di-deploy, sebelum human testing.
3. Hapus akun dan preferensi notifikasi. Belum ada API-nya, dan toggle notifikasi di Pengaturan masih pratinjau. Nomor HP, foto, dan preferensi profil belum bisa diubah.
4. AI: AI-008 (chat demo yang menanyakan saldo masih diarahkan ke RAG, bukan ringkasan demo), jalankan uji AI-009 dan AI-010, jawaban ide kado kadang memakai "Anda", dan cek ulang balasan curhat dengan Gemini di produksi.
5. Deep link untuk token verifikasi dan reset (sekarang ditempel manual), serta masuk dengan Google.
6. Mode demo tidak bisa dibuka dari aplikasi. Putuskan apakah dihidupkan lagi atau kodenya dihapus.
7. Detail Financial Runway di Flutter belum memakai `GET /finance/runway`.
8. Bug laten: `entities.Transaction.CategoryIsShared` ber-default `true` di GORM, sehingga transaksi dengan kategori privat akan gagal FK. Belum ada API yang membuat kategori privat.
9. Migrasi ke `material_ui` sekaligus menaikkan versi Flutter tim.

## Cara kerja (human in the loop)
- Untuk tugas yang menyentuh lebih dari satu file, auth, migrasi, atau perhitungan keuangan: tulis rencana singkat (file yang diubah, pendekatan, cara menguji), lalu tunggu persetujuan sebelum mengedit.
- Kerjakan satu fitur atau issue pada satu waktu. Tanyakan jika kebutuhan ambigu atau cakupan perlu diperluas.
- Minta persetujuan sebelum menambah dependensi, mengubah skema atau kontrak API, atau menghapus file.
- Jangan commit atau push kecuali diminta. Sebelum commit, tampilkan ringkasan diff dan usulan pesan commit.
- Jangan tambahkan Co-Authored-By, Claude-Session, atau teks "Generated with Claude Code" pada commit dan PR.
- Setelah mengubah kode, jalankan pemeriksaan yang relevan dan laporkan hasilnya apa adanya. Jangan melemahkan atau menghapus tes agar lulus.
- Baca hanya file yang relevan dengan tugas.

## Compact instructions
Saat meringkas percakapan, pertahankan rencana yang disetujui, file yang diubah, hasil tes, dan pekerjaan yang tersisa.
