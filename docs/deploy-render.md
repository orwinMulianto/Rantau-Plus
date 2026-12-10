# Deploy Rantau+ ke Render (Neon + Gemini + Brevo)

Panduan ini memasang backend Rantau+ di paket gratis Render. Satu container Docker menjalankan dua proses:

```
Flutter (APK release) ──HTTPS──> Render Web Service (Docker, Singapore)
                                   ├─ Go API      0.0.0.0:$PORT   (publik)
                                   └─ AI Service  127.0.0.1:8081  (internal)
                                        │               │              │
                                        ▼               ▼              ▼
                                 Neon PostgreSQL  Gemini (LLM)   Brevo (SMTP)
```

AI Service tidak terbuka ke internet. Go memanggilnya lewat loopback di container yang sama.

Kuota dan aturan paket gratis Render, Neon, Gemini, dan Brevo dapat berubah. Periksa halaman harga masing-masing sebelum deploy.

## File terkait

| File | Fungsi |
| --- | --- |
| `Dockerfile` | Build binary Go `api` dan `migrate` (dengan data zona waktu tertanam), lalu image runtime Node 22 berisi AI Service. Berjalan sebagai user `node`. |
| `deploy/start.sh` | Menjalankan migrasi, AI Service, lalu API pada `0.0.0.0:$PORT`. Jika salah satu proses berhenti, container keluar dengan kode 1 agar Render menyalakannya ulang. |
| `.dockerignore` | Mengecualikan `.env`, `mobile/`, `.git`, dan berkas yang tidak diperlukan. |
| `render.yaml` | Blueprint Render: web service Docker, plan free, region Singapore, health check `/healthz`. |

Migrasi berjalan setiap container start. Migrasi yang sudah diterapkan dilewati, jadi aman diulang.

## 1. Siapkan layanan eksternal

### Neon (database)

1. Buat project baru dengan PostgreSQL 17 di region Singapore (`ap-southeast-1`).
2. Salin **direct connection string** (bukan yang _pooled_). Pastikan diakhiri `?sslmode=require`.
   Contoh bentuk: `postgres://USER:PASSWORD@ep-xxxx.ap-southeast-1.aws.neon.tech/neondb?sslmode=require`

### Google Gemini (LLM)

1. Masuk ke Google AI Studio dengan akun Google, lalu buat API key.
2. Pilih model Gemini yang mendukung **function calling** dari daftar model yang berlaku. AI Companion memilih fungsi keuangan lewat function/tool calling, jadi model tanpa fitur ini tidak bisa dipakai.
3. Periksa key dan nama model dari laptop sebelum deploy:
   ```powershell
   $key = Read-Host "Gemini API key" -AsSecureString
   $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($key))
   try {
     $r = Invoke-RestMethod https://generativelanguage.googleapis.com/v1beta/openai/models -Headers @{ Authorization = "Bearer $plain" }
     $r.data.id | Sort-Object
   } catch { "Gagal: " + $_.Exception.Message } finally { Remove-Variable plain }
   ```
   Nama model untuk `AI_LLM_MODEL` ditulis tanpa awalan `models/`.

Endpoint yang dipakai: `https://generativelanguage.googleapis.com/v1beta/openai/chat/completions` (kompatibel dengan format OpenAI, sehingga AI Service tidak perlu diubah). Isi pesan chat pengguna dikirim ke Google; cantumkan hal ini di kebijakan privasi aplikasi. Pada kuota gratis, Google dapat memakai data permintaan untuk meningkatkan layanannya; periksa ketentuan Gemini API yang berlaku.

Model Gemini dengan mode _thinking_ memakai sebagian batas token jawaban untuk proses berpikir. AI Companion membatasi jawaban 1.024 token, jadi jika jawaban sering terpotong atau kosong, pilih model tanpa _thinking_ atau varian yang lebih ringan.

### Brevo (email)

1. Buat akun Brevo dan verifikasi alamat pengirim (menu _Senders_). Alamat ini menjadi `AUTH_SMTP_FROM`.
2. Buka menu _SMTP & API_, buat **SMTP key**. Catat _SMTP login_ (username) dan key (password).
3. Gunakan port **2525**. Paket gratis Render diketahui memblokir port SMTP standar (25, 465, 587); periksa kembali dokumentasi Render.

Pengirim dengan alamat Gmail gratis bisa masuk folder spam karena tidak lolos DKIM untuk domain gmail.com. Untuk produksi, gunakan domain sendiri dan atur SPF/DKIM di Brevo.

### Kunci token email

Buat kunci baru khusus produksi. Jangan memakai kunci dari `.env` lokal.

```powershell
$b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); [Convert]::ToBase64String($b)
```

## 2. Buat service di Render

1. Pastikan perubahan yang ingin dirilis sudah ada di branch `main` (alur Git: `feat/*` → `develop` → `main`). `render.yaml` men-deploy dari `main`.
2. Di dashboard Render pilih **New → Blueprint**, hubungkan repositori, lalu Render membaca `render.yaml`.
3. Isi variabel yang ditandai rahasia:

| Variabel | Nilai |
| --- | --- |
| `DATABASE_URL` | Direct connection string Neon dengan `sslmode=require` |
| `AI_LLM_MODEL` | Nama model Gemini yang mendukung function calling, tanpa awalan `models/` |
| `AI_LLM_API_KEY` | API key dari Google AI Studio |
| `AUTH_SMTP_FROM` | Alamat pengirim yang sudah diverifikasi di Brevo |
| `AUTH_SMTP_USERNAME` | SMTP login Brevo |
| `AUTH_SMTP_PASSWORD` | SMTP key Brevo |
| `AUTH_EMAIL_TOKEN_KEY` | Kunci Base64 32 byte dari langkah 1 |
| `AUTH_TRUSTED_PROXIES` | Kosongkan dulu; lihat bagian 4 |
| `GOOGLE_PLACES_API_KEY` | Opsional. Kosong berarti pencarian makan tidak aktif |

Variabel lain sudah terisi di `render.yaml`: `AI_SERVICE_URL=http://127.0.0.1:8081`, `AI_COMPANION_ENABLED=true`, `AI_LLM_URL` Gemini, `RANTAU_DEMO=false`, dan `AUTH_SMTP_ADDR=smtp-relay.brevo.com:2525`. `PORT` disediakan Render.

4. Deploy. Di log, urutan yang benar adalah baris `Migrasi diterapkan: ...` (atau `Database sudah menggunakan skema terbaru.`), `Rantau+ AI Service berjalan pada 127.0.0.1:8081`, lalu `Rantau+ API mendengarkan alamat 0.0.0.0:<PORT> (demo=false)`.

Jika container berhenti saat start, log menampilkan variabel yang salah. Contoh: `AUTH_EMAIL_TOKEN_KEY harus berisi 32 byte acak dalam format Base64` atau `PostgreSQL gagal dihubungi`.

## 3. Periksa hasil deploy

Ganti `<app>` dengan nama service Render.

```powershell
Invoke-RestMethod https://<app>.onrender.com/healthz   # {"data":{"status":"ok"}}
Invoke-RestMethod https://<app>.onrender.com/readyz    # database: ready
```

Lalu uji dari aplikasi: daftar akun hingga email verifikasi masuk, login, Financial Setup, dashboard, chat AI, dan pengingat.

## 4. IP pengguna di belakang proxy (`AUTH_TRUSTED_PROXIES`)

Rate limit daftar, login, dan reset password memakai IP klien. Jika backend hanya melihat IP proxy Render, semua pengguna berbagi satu kuota, sehingga satu orang yang salah login berkali-kali bisa memblokir login orang lain.

Cara memeriksa tanpa mengubah kode:

1. Login dari dua jaringan berbeda dalam 15 menit, misalnya HP dengan data seluler dan laptop dengan Wi-Fi. Jendela rate limit login adalah 15 menit.
2. Jalankan di SQL Editor Neon:
   ```sql
   SELECT count(*) FROM auth_rate_limits WHERE scope = 'login:ip';
   ```
   IP disimpan sebagai hash, jadi yang dibandingkan hanya jumlah barisnya.
3. Jika hasilnya **1**, backend hanya melihat IP proxy. Isi `AUTH_TRUSTED_PROXIES` dengan rentang IP proxy Render (spasi sebagai pemisah, format IP atau CIDR) sesuai dokumentasi Render, lalu ulangi pemeriksaan. Jika berjumlah 2, IP pengguna sudah terbaca.

Jangan mengisi `0.0.0.0/0`. Nilai itu membuat siapa pun dapat memalsukan IP lewat header `X-Forwarded-For`.

## 5. Build aplikasi Flutter

```powershell
Set-Location mobile
flutter build apk --release --dart-define=API_BASE_URL=https://<app>.onrender.com
```

APK ada di `mobile/build/app/outputs/flutter-apk/app-release.apk`. Izin `INTERNET` sudah ada di manifest utama. HTTP biasa hanya diizinkan di build debug, jadi build release wajib memakai HTTPS.

## Batasan paket gratis

- **Server tidur** setelah beberapa menit tanpa trafik. Request pertama sesudahnya butuh waktu lebih lama, sedangkan timeout Flutter 10 detik, sehingga pengguna mungkin perlu menekan coba lagi. Database Neon juga tidur saat tidak dipakai. Untuk demo, pinger gratis (misalnya cron-job.org ke `/healthz` tiap 10 menit) dapat menjaga server tetap menyala; satu service yang menyala terus masih muat dalam kuota jam gratis Render.
- **Riwayat chat AI** disimpan di RAM dan hilang saat server tidur atau restart.
- **Email** dikirim worker di proses API. Saat server tidur, email baru diproses setelah ada request yang membangunkan server; pendaftaran sendiri sudah membangunkannya.

## Uji image di komputer lokal

Butuh Docker Desktop dan database Compose (`docker compose up -d db`). Perintah di bawah memakai database kosong terpisah, tanpa SMTP dan tanpa LLM, untuk memeriksa migrasi, API, dan sambungan internal ke AI Service.

```powershell
docker build -t rantau-plus:local .
docker exec isitrantau-db-1 createdb -U rantau rantau_deploy_test
docker run -d --name rantau-deploy-test --network isitrantau_default -p 127.0.0.1:18080:10000 `
  -e PORT=10000 -e "DATABASE_URL=postgres://rantau:rantau_dev@db:5432/rantau_deploy_test?sslmode=disable" `
  -e RANTAU_DEMO=true -e AI_COMPANION_ENABLED=false rantau-plus:local
Invoke-RestMethod http://127.0.0.1:18080/readyz
Invoke-RestMethod http://127.0.0.1:18080/api/v1/demo/assistant/chat -Method Post -ContentType 'application/json' `
  -Body '{"skill":"finance","message":"Apa itu Safe-to-Spend?"}'

# Bersihkan
docker container rm --force rantau-deploy-test
docker exec isitrantau-db-1 dropdb -U rantau rantau_deploy_test
```

Nama jaringan `isitrantau_default` dan container `isitrantau-db-1` mengikuti nama folder proyek; sesuaikan jika berbeda (`docker network ls`).
