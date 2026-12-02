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
- **AI Companion** adalah maskot percakapan berbahasa Indonesia yang singkat dan hangat. Ia dapat merangkum keuangan, menyimulasikan belanja, mencari tempat makan, menjelaskan konsep dari panduan bersumber, dan mendengarkan curhat tanpa mengakses data keuangan.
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

Alur chat personal: Go memvalidasi pesan, AI Service memilih maksimal satu fungsi (`financial_summary`, `simulate_purchase`, `find_food`, `lookup_guide`), lalu Go memvalidasi argumen dan menjalankannya. Pertanyaan anggaran dasar punya fallback aturan lokal saat model offline.

## Struktur

| Lokasi | Tanggung jawab |
| --- | --- |
| `backend/cmd/api/`, `backend/cmd/migrate/` | Entry point API dan migrasi |
| `backend/internal/httpserver/` | Router, `/healthz`, `/readyz` |
| `backend/internal/modules/{auth,finance,assistant}/` | Modul per fitur (Controller–Service–Repository) |
| `backend/internal/domain/finance/` | Perhitungan murni, tanpa HTTP atau database |
| `backend/internal/integration/{assistant,places,authmail}/` | Klien layanan eksternal |
| `backend/database/` | Entity GORM, koneksi, migrasi |
| `ai-service/src/skills/` | Companion (tool calling) dan skill finance |
| `ai-service/src/rag/`, `src/providers/`, `knowledge/` | Retrieval, adapter model, korpus |
| `mobile/lib/core/` | Konfigurasi, jaringan, format, tema |
| `mobile/lib/features/` | `dashboard`, `financial_setup`, `ai_companion` (lapisan `data/` dan `presentation/`) |

## API

- `/api/v1/auth/*`: daftar, verifikasi email, login, refresh, sesi, password. Kontrak ada di `docs/autentikasi-backend.md`.
- `/api/v1/finance/setup` (GET, PUT), `/setup/preview` (POST), `/api/v1/finance/summary` (GET), `/api/v1/finance/categories` (GET), `/api/v1/finance/transactions` (GET, POST), `/api/v1/finance/transactions/:id` (PATCH, DELETE), `/api/v1/finance/obligations` (GET, POST), `/obligations/:id` (PATCH, DELETE), `/obligations/:id/pay` (POST): perlu bearer token.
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
- Emulator Android mengakses API lewat `10.0.2.2`; ganti dengan `--dart-define=API_BASE_URL=...`. HTTP lokal perlu `usesCleartextTraffic` pada manifest debug.

## Konvensi

- Migrasi: tambahkan versi baru pada daftar di `database/migration.go` dengan isi di `database/schema_steps.go`. Versi terakhir `000006_obligation_notes`. Jangan ubah migrasi yang sudah diterapkan. Nomor migrasi dipesan lewat GitHub Issue.
- Zona waktu mengikuti akun, default `Asia/Jakarta`. Tanggal berformat `YYYY-MM-DD`.
- Financial Setup: tanggal pemasukan harus setelah hari ini, maksimal 50 kewajiban, jatuh tempo kosong mengikuti tanggal pemasukan.
- Riwayat chat disimpan di RAM per sesi: 4 pasang pesan, kedaluwarsa 30 menit.
- Data Google Places ditampilkan beserta atribusinya.
- Alur Git: `main` (rilis) ← `develop` (integrasi) ← `feat/<fitur>`. Buat branch dari `develop` terbaru dan ajukan PR ke `develop`. Ikuti `.github/pull_request_template.md`.

## Status dan prioritas

Sudah ada: autentikasi, Financial Setup, dashboard (demo dan personal), AI Companion. Di backend juga sudah ada API transaksi dan kategori, batas harian terkunci, API tagihan dengan Tandai Lunas, serta Simulasi Hemat: fungsi domain (`domain/finance/savings.go`) dan endpoint personal (`POST /api/v1/finance/simulations/daily-spending`). Layar Flutter Simulasi Hemat belum disambungkan.

Endpoint Simulasi Hemat sudah diuji dengan HTTP loopback, PostgreSQL terisolasi, dan sesi bearer sintetis melalui middleware autentikasi asli: isolasi akun, sesi kedaluwarsa/dicabut, validasi, dan data tidak berubah. `SummaryForAccount` membaca periode dan total dalam transaksi baca-saja `REPEATABLE READ`, sehingga perubahan Financial Setup di antara kedua query tidak mencampur kondisi lama/baru. Tes PostgreSQL memakai barrier setelah query periode untuk membuktikan writer dapat commit, pembacaan yang sedang berjalan tetap konsisten, dan request berikutnya melihat kondisi baru. Tes jam tetap mencakup sebelum/tepat tengah malam Jakarta, Makassar, Jayapura, tanggal pemasukan, serta fallback zona waktu. Ini bukan bukti pengujian UI atau beban produksi.

Belum ada layar Flutter untuk: Transaksi dan Catat Cepat, Rencana dan Kewajiban, Detail Safe-to-Spend, Detail Financial Runway, Profil, dan Life Reminder (rancangan di `docs/fitur-ui-ux.md`). Tabel `reminders` belum dipakai API. Urutan pekerjaan ada di `docs/rencana-api-transaksi.md`. Periksa kode terbaru sebelum menganggap daftar ini masih berlaku.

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
