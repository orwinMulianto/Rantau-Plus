# Handoff Rantau+: Insight, AI Companion, Profil dan Pengaturan

Tanggal: 6 Desember 2026. Paket incremental setelah Rantau_Pages_18_Update.zip. Fokus Flutter; backend Go dan skema database tidak diubah. Angka di preview bersifat ilustrasi, bukan financial engine.

## Status integrasi

| Fitur | Sumber produksi sekarang | Yang tersedia pada preview lokal |
| --- | --- | --- |
| Safe-to-Spend dan runway | GET /api/v1/finance/summary | Empat state pemakaian: 0, 25.000, 50.000, 85.000 |
| Rincian harian/grafik 7 hari | GET /api/v1/finance/transactions?type=EXPENSE&page=n | Riwayat lokal, termasuk perubahan transaksi |
| Simulasi hemat | POST /api/v1/finance/simulations/daily-spending | Respons ilustrasi, tidak membuat transaksi |
| AI chat | POST /api/v1/assistant/chat | Intro, loading 1,2 detik, jawaban, klarifikasi, mingguan, gagal/retry |
| Nama/email profil | GET /api/v1/auth/me | Piper dengan foto contoh Figma |
| Edit profil, WhatsApp, kota, foto | Belum ada route pada backend ini | AccountRepository dalam memori |
| Preferensi notifikasi | Belum ada route | Toggle dan simpan dalam memori; tidak menjadwalkan notifikasi |
| Logout | POST /api/v1/auth/logout + clearSession lokal | Memutus sesi MockClient lokal |
| Bahasa/tema | Bahasa Indonesia, tema terang | Sama; English dan dark mode belum diimplementasikan |

Backend auth tetap diperlukan untuk mode produksi. Preview menggunakan MockClient terpisah dan tidak memanggil API sungguhan. Tidak ada akun, token nyata, atau kunci LLM dalam fixture.

## Sumber angka dan tanggal

FinanceInsightPage menerima ringkasan awal dari HomeController lalu memuat ulang ringkasan terbaru. Nominal harian memakai `daily_limit`, `spent_today`, dan `remaining_today` dari Go. Jika field tidak tersedia, UI menyatakan belum tersedia; tidak menebak pemakaian dari saldo. Nilai utama dapat negatif; kartu sisa harian dibatasi nol untuk representasi UI seperti frame 66:4506. Label tersisa memakai `period.remaining_days`.

Rincian harian mengecualikan `obligation_payment` agar sesuai dengan pemakaian harian Go. Grafik tetap mencakup pelunasan. Rincian harian menggunakan `period.as_of_date` dari server, bukan tanggal perangkat. Riwayat expense dibaca per halaman 50 hingga melewati jendela tampilan (hari ini/7 hari). Ini mengandalkan pengurutan backend yang sudah ada: transaction_date DESC, created_at DESC, id DESC. Kegagalan riwayat ditampilkan dengan retry; tidak diganti data tiruan. Untuk data sangat besar, tambahkan filter tanggal atau endpoint agregasi Go agar tidak harus membaca banyak halaman.

Grafik adalah agregasi tampilan transaksi expense 7 hari, termasuk pelunasan kewajiban. Grafik bukan pengganti average_daily_spending Go, dan diberi catatan karena pelunasan tidak dihitung dua kali pada belanja harian. Status risiko memakai `risk_status` server. Selisih runway terhadap target hanya selisih dua angka respons untuk ditampilkan.

## Simulasi harian: kontrak yang sudah ada

Request private:

```json
{"daily_spending":50000}
```

Jangan mengirim parameter target tambahan: handler Go hanya menerima satu key tersebut. Target mengikuti periode akun dan ditampilkan baca-saja. Untuk mengubah target, atur ulang periode lewat Pengaturan → Periode Perencanaan.

Respons `data` memuat:

```json
{
  "currency":"IDR",
  "available_funds":1300000,
  "daily_spending":50000,
  "remaining_days":20,
  "current_runway_days":16.25,
  "current_runway_gap_days":-3.75,
  "simulated_runway_days":26,
  "simulated_runway_gap_days":6,
  "enough_until_next_income":true
}
```

UI menghapus hasil lama ketika input berubah, membatasi nominal integer positif maksimal 15 digit, mengunci tombol selama request, dan menampilkan error asli yang aman. Tidak ada POST transaksi atau PUT setup pada simulasi.

Koreksi contoh Figma: 66:3814 menampilkan input 250.000 tetapi hasil berdasarkan 50.000; 66:3892 menampilkan 13 hari pada hasil tetapi 136 hari pada kartu. UI memakai `daily_spending` dan `simulated_runway_days` respons yang sama di semua lokasi. Target bukan diisi angka hasil simulasi. Angka Figma tidak dipertahankan sebagai data produksi.

## AI: kontrak sekarang dan penambahan opsional

`CompanionReply.ask` memakai POST `/api/v1/assistant/chat`, body `{"message":"..."}`, Bearer dari RantauApi. Pesan maksimal 1.000 karakter; satu request berjalan pada satu waktu. Retry mengganti hasil turn yang gagal sehingga pertanyaan tidak digandakan. Keluar halaman membuang tampilan percakapan; tidak ada local persistence chat baru. Backend dapat menyimpan konteks per sesi sesuai implementasinya sendiri.

Respons Go yang sudah didukung: `mode`, `answer`, `financial`, `simulation`, `actions` (teks), `sources[].title`. Detail angka dapat dibuka di bagian Rincian keuangan agar tidak menduplikasi paragraf jawaban. Tidak ada HTML atau URL respons yang dieksekusi sebagai navigasi. Shortcut Safe-to-Spend dan atur periode memanggil callback aplikasi yang tetap.

Untuk persis mendukung state klarifikasi dan ringkasan mingguan terstruktur, backend perlu menambahkan field **opsional** berikut. Saat ini hanya MockClient preview yang mengirimnya; frontend tetap mendukung respons Go lama tanpa field tersebut:

```json
{
  "mode":"clarification",
  "title":"Boleh! Kita mulai dari mana?",
  "answer":"Pilih satu kategori agar saranku lebih tepat.",
  "suggestions":["Makanan dan minuman","Transportasi","Pengeluaran lainnya"],
  "transactions":[]
}
```

`transactions`, jika dikirim, harus memakai DTO transaksi yang sudah ada (`id`, `type`, `amount`, `date`, `title`, `category`, `note`, `obligation_payment`). Ringkasan mingguan dan daftar transaksi harus berasal dari Go dengan akun sesi yang sama. Jangan meminta LLM mengarang angka total/rata-rata. Judul opsional; tanpa judul UI memakai Jawaban Rantau. `suggestions` dikirim sebagai pesan biasa ketika ditekan, bukan perintah yang otomatis mengubah finansial. Rekomendasi makanan yang memerlukan lokasi masih melalui halaman Cari Makan; tidak ada izin lokasi baru di chat ini.

Untuk menambah field tersebut, sesuaikan `backend/internal/modules/assistant/dto.go`, builder jawaban mingguan/klarifikasi, validasi output, dan test kontrak. Ini rencana integrasi, bukan perubahan Go dalam ZIP.

## Profil dan preferensi: titik integrasi

Interface `AccountRepository` ada di `mobile/lib/features/profile/data/account_repository.dart`. Default `ReadOnlyAccountRepository(AuthApi)` hanya memanggil GET me. Karena backend belum menyediakan mutasi, tombol simpan edit dan preferensi dinonaktifkan dengan penjelasan; kamera menampilkan informasi unggah belum tersedia. Tidak ada respons sukses palsu.

Adapter baru dapat diinjeksi melalui `RantauApp(accountRepository: ...)` → FinanceWorkspace. Di AuthFrontendApp pada fase ready, buat repository yang memakai RantauApi yang sama. Hindari membuat klien/sesi kedua. ProfilePage mengembalikan nama yang tersimpan untuk memperbarui sapaan HomeController tanpa request finansial tambahan.

Kontrak berikut **usulan**, belum ada route dan tidak dipanggil produksi sekarang:

| Operasi yang perlu dibuat | Saran kontrak |
| --- | --- |
| Baca profil lengkap | Perluas GET /auth/me: name, email, whatsapp, city, avatar_url |
| Simpan profil | PATCH /auth/profile, body name/whatsapp/city; email tidak dapat diubah |
| Unggah/hapus foto | Endpoint multipart terautentikasi + delete; URL HTTPS dan ukuran/tipe file tervalidasi |
| Baca/simpan preferensi | GET/PATCH /auth/preferences; empat boolean notifikasi |

Implementasikan repository Go, migrasi PostgreSQL berversi, dan identitas dari sesi, bukan user_id dari body. Validasi server: nama wajib 1–100 karakter, kontrol karakter ditolak; kota wajib maksimal 100; WhatsApp opsional 8–15 digit setelah normalisasi +/spasi/tanda hubung; email baca-saja. UI mengirim string yang dipangkas, adapter bertanggung jawab mengubah field ke nama API yang disepakati. Validasi server tetap otoritatif.

`AccountDetails.avatarAsset` hanya digunakan fixture lokal. Untuk produksi, ganti/perluas model dengan URL HTTPS tervalidasi dan fallback inisial; jangan gunakan foto Piper untuk semua akun. ZIP produksi tidak menyertakan foto contoh. Pemilih kamera/galeri dan plugin image_picker belum ditambahkan: tombol preview hanya memilih foto contoh atau inisial.

Preferensi notifikasi tidak sama dengan penjadwalan. Setelah backend siap, tentukan timezone akun, waktu kirim, izin Android/iOS, penanganan permission denied, sinkronisasi perubahan jadwal, dan deduplikasi ID. Integrasikan dengan handoff-rencana-pengingat.md. Jangan tampilkan sukses notifikasi aktif sebelum penjadwalan benar-benar ada.

Bahasa English dan dark mode sengaja belum dapat dipilih karena terjemahan/tema gelap belum tersedia. Untuk tahap berikutnya gunakan Flutter localization dengan ARB dan ThemeMode, kemudian aktifkan kontrolnya. Dialog Privasi dan keamanan saat ini menjelaskan perilaku token/chat; bukan kebijakan hukum atau fitur penghapusan akun.

## Logout dan navigasi

Dialog konfirmasi mengikuti Figma; Batal tidak memanggil API. Konfirmasi memanggil logout yang sudah ada dan selalu membersihkan sesi lokal. Jika server tidak terjangkau, informasi kegagalan pencabutan sesi hanya ditampilkan bila widget masih hidup; AuthFrontendApp tetap kembali ke welcome saat sesi lokal kosong.

Form edit/profil memakai konfirmasi buang perubahan yang sudah ada. Workspace mengecek PopScope sebelum berpindah tab. Jika form menahan navigasi, tab belum berubah; setelah konfirmasi keluar pengguna dapat memilih tab lagi. Navbar dan shortcut tetap memakai animasi tekan yang telah disetujui, bukan overlay persegi. Reduce-motion dihormati.

## Pemeriksaan penerimaan oleh tim

1. Backend nyata: email/nama dari GET me; login, refresh, logout tetap berjalan.
2. Summary dengan field harian kosong, remaining negatif, runway null dan status AMAN/WASPADA/BERISIKO.
3. Lebih dari 50 transaksi pada tanggal yang sama: pagination tetap memunculkan rincian lengkap.
4. Simulasi 50.000 dan 100.000, response error, input berubah setelah hasil, tombol ditekan berulang.
5. AI loading, retry, rate limit, token kedaluwarsa, pesan panjang, tutup halaman saat request berjalan.
6. Edit profil invalid/valid/nomor opsional, email tidak dapat diubah, simpan gagal, batal perubahan.
7. Pengaturan di preview menyimpan hanya selama proses berjalan; restart mereset, tanpa notifikasi sungguhan.
8. Android keyboard/back/system bar; iPhone safe area/keyboard. Build native belum dijalankan pada lingkungan validasi ini.
