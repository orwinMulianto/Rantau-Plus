# Rantau+ localization handoff — Indonesia / English

6 Desember 2026. Pembaruan incremental setelah Rantau_Insight_AI_Profile_18_Designs.zip. Flutter SDK yang digunakan untuk validasi: 3.41.7 / Dart 3.11.5.

## Yang selesai di frontend

- Dua katalog ARB: lib/l10n/app_id.arb dan app_en.arb. Semua key setara; pesan dinamis memakai placeholder dan English memakai plural tunggal/jamak.
- flutter gen-l10n menghasilkan lib/l10n/generated/. File generated disertakan agar IDE langsung mengenali import, namun jangan mengeditnya manual.
- Bahasa mengikuti pilihan perangkat untuk id/en; perangkat berbahasa lain memakai Indonesia sebagai fallback. Pilihan manual Indonesia/English dan Follow device tersedia di Pengaturan.
- Preferensi disimpan lewat SharedPreferencesAsync, key rantau.preferences.language.v1. Token dan penyimpanan sesi tidak diubah. Logout tidak menghapus bahasa.
- Bahasa diterapkan langsung, tanpa restart, tanpa mengganti navigator key karena perubahan bahasa, dan tanpa menghapus controller input/riwayat navigasi.
- Pilihan bahasa tetap aktif walaupun backend belum mendukung simpan profil/preferensi. Tombol simpan preferensi notifikasi tetap terpisah dari bahasa.
- Label auth, onboarding, financial setup, beranda, insight, simulasi, transaksi, makanan, rencana/pengingat, AI chrome, profil, dialog, validasi, tooltip dan semantik memakai katalog. Form readonly menyegarkan label tanggal/kategori/pengulangan ketika bahasa berubah; isian pengguna dipertahankan.
- Nilai uang tetap rupiah bulat. Contoh tampilan Indonesia Rp65.000, English Rp65,000. Tanggal pada API tetap ISO yyyy-MM-dd. Format tampilan bulan/hari mengikuti bahasa. Perhitungan financial engine tidak dipindah ke Flutter.
- Error input tetap memakai border merah dan panel turun yang sama. Simpan bahasa yang gagal diberi pesan; pilihan saat ini tetap bisa digunakan dan pengguna dapat mencoba menyimpan lagi.

## Struktur dan aturan pengembangan

| File | Tanggung jawab |
| --- | --- |
| lib/core/localization/app_language.dart | Controller bersama, mengikuti OS dan persistensi pilihan |
| lib/l10n/app_id.arb / app_en.arb | Sumber copywriting dua bahasa |
| lib/l10n/generated/ | Hasil gen-l10n, bukan sumber edit manual |
| lib/l10n/app_strings.dart | Bridge migrasi teks UI lama ke resource generated, pemetaan error berbasis code |
| lib/core/localization/category_labels.dart | Hanya menerjemahkan nama kategori bertanda default |
| AuthFrontendApp / RantauApp | Memasang locale, delegate, supportedLocales dengan controller yang sama |
| lib/app/run_frontend.dart | Memuat preferensi sebelum frame aplikasi pertama |
| lib/core/format/finance_format.dart / finance_dates.dart | Format tampilan, tidak mengubah nilai atau tanggal API |

Key messageNNN adalah ID resource yang stabil. Jangan menomori ulang key yang sudah ada saat menambah pesan. app_strings.dart mempertahankan literal Indonesia lama sebagai lookup UI agar migrasi bisa dilakukan tanpa mengubah kontrak data. Terjemahan English berada di ARB, bukan string bersyarat yang tersebar pada widget. Untuk pesan baru, tambahkan resource ARB beserta metadata placeholder dan panggil generated getter/method atau tambahkan bridge yang sesuai. Jalankan flutter gen-l10n setelah perubahan.

Helper tr hanya untuk teks milik UI, bukan nama pengguna, nama tagihan, judul/catatan transaksi, hasil pencarian, alamat restoran, atau isi chat. localizeError hanya digunakan pada saluran error. Widget mengamati Localizations agar layar yang tersimpan pada IndexedStack juga menyegarkan bahasa. Controller bahasa dan dua katalog dibagi bersama; jangan membuat singleton kedua untuk auth atau fitur tertentu.

## Backend yang masih perlu dihubungkan

### Preferensi bahasa request

RantauApi sekarang mengirim header Accept-Language: id atau en. URL, bearer token, request body dan nominal tidak berubah. Backend Go saat ini boleh mengabaikan header tersebut; frontend tidak mengirim field JSON baru ke handler yang memvalidasi body secara ketat.

Tugas tim backend:

1. Baca header tersebut lewat middleware, whitelist id/en dan default id. Jangan jadikan locale sebagai identitas akun.
2. Teruskan preferensi bahasa ke layanan AI pada request baru. Tetap hitung saldo, runway dan simulasi di Go; model hanya menjelaskan hasil.
3. Email verifikasi/reset dan notifikasi memerlukan template backend dua bahasa. Flutter tidak bisa menerjemahkan email yang dikirim server.
4. Jika ingin bahasa tersinkron lintas perangkat, buat kontrak akun yang disepakati kemudian; paket ini belum membuat endpoint bahasa atau migrasi database.
5. Tinjau parser nominal/intent chat English dan korpus RAG. Header saja tidak menjamin backend lama dapat menjawab dalam English.

### Error API

ApiFailure.code dipertahankan. Frontend mengenali antara lain INVALID_CREDENTIALS, INVALID_SESSION, UNAUTHORIZED, INVALID_TOKEN, RATE_LIMITED, CHAT_BUSY, COMPANION_UNAVAILABLE, GUIDE_UNAVAILABLE dan SETUP_REQUIRED. Pesan Indonesia asli tetap dipertahankan pada mode Indonesia; pada English, code yang dikenal menentukan terjemahan UI. Pesan/kode yang belum dikenal tetap mengikuti respons server, bukan diterjemahkan dengan layanan pihak ketiga. Tim perlu melengkapi code stabil untuk semua validasi bisnis agar tidak ada pesan Indonesia di mode English.

Jangan memakai pesan manusia sebagai key kontrak API. Jangan memasukkan kata sandi, token atau informasi sensitif dalam error. Bridge hanya mengingat pemetaan pesan error ke code selama proses aplikasi berjalan; tidak menulisnya ke disk.

### Kategori bawaan vs data pengguna

GET categories sudah memiliki is_default. FinanceCategory sekarang menyimpan flag tersebut, dan daftar/pemilih kategori menerjemahkan nama kategori bawaan. Nama kategori buatan pengguna tetap asli meskipun persis sama dengan nama default.

DTO kategori di dalam transaksi saat ini hanya menjamin id dan name. FinanceTransaction sudah menerima field opsional category.is_default. Tanpa flag ini, nama kategori pada riwayat/detail tetap ditampilkan sesuai data server untuk menghindari terjemahan keliru pada kategori pengguna. Untuk konsistensi penuh, tambahkan is_default atau code kategori stabil pada DTO transaksi dan response mutation. Tidak ada perubahan nama/ID kategori di database dari frontend.

Judul transaksi juga bisa berasal dari kategori ketika note kosong. Sebaiknya backend memberi title_source atau memisahkan user note dan category label agar frontend tidak perlu menebak apakah judul boleh dilokalkan.

### Konten AI dan Places

Judul/jawaban/saran dari backend tetap dalam bahasa respons. Percakapan yang sudah ada tidak diterjemahkan ulang ketika pengguna mengganti bahasa. Request selanjutnya memakai header terbaru. Rincian finansial yang dirender oleh frontend memformat ulang uang/hari mengikuti bahasa; angka mentah tidak berubah.

Nama restoran, alamat, atribusi provider dan catatan pengguna tetap asli. Preview lokal mencontohkan jawaban English, tetapi contoh tersebut bukan bukti backend produksi sudah menerapkan locale. Query pencarian Places yang sudah ada tetap mengikuti kontrak backend; jangan mengubah nama restoran atau data provider untuk membuatnya tampak English.

## Dependency dan pemasangan

Paket menambahkan flutter_localizations dari SDK, intl 0.20.2 (pin milik Flutter SDK ini), shared_preferences 2.5.3 dan flutter.generate: true. Installer menggabungkan pubspec.yaml, bukan mengganti seluruhnya. Paket tidak memasang dependency_overrides, tidak mengubah versi meta, dan tidak mengganti pubspec.lock; flutter pub get memilih dependency yang memenuhi konfigurasi proyek pengguna.

Konfigurasi flutter_native_splash, flutter_launcher_icons, nama aplikasi, launcher icon, Android/iOS native files dan aset branding yang sudah diubah pengguna dipertahankan. Dependency resolution juga diperiksa dengan flutter_native_splash 2.4.7 dan flutter_launcher_icons 0.14.4. Ini pemeriksaan dependency, bukan build APK/IPA. Jika proyek masih memaksa flutter_native_splash 2.4.8 pada SDK ini, selesaikan konflik meta terlebih dahulu sesuai perbaikan 2.4.7.

Dialog izin OS mengikuti konfigurasi/platform perangkat. Paket ini melokalkan UI penjelasan izin di Flutter; teks native khusus iOS seperti NSLocationWhenInUseUsageDescription tetap perlu resource InfoPlist.strings id/en pada tahap rilis iOS. Jangan mengganti nama brand Rantau+ atau menerjemahkan logo.

## Checklist penerimaan di HP

- Indonesia → English → Indonesia tanpa restart, termasuk tab yang sudah dibuka.
- Tutup proses dan buka ulang tanpa PREVIEW_LANGUAGE; pilihan terakhir tetap berlaku.
- Logout/login tidak menghapus bahasa; mengikuti perangkat kembali merespons perubahan bahasa OS.
- Form berisi nama/catatan Indonesia tidak berubah, password tidak berubah, dan error form berpindah bahasa.
- Singular/plural: 1 day, 2 days, 1 second, 2 seconds. IDR tetap IDR; body nominal tetap integer.
- Tampilan 320 px, ukuran font OS besar, keyboard, dialog, chip/tab/navbar dan tombol panjang.
- Simpan bahasa gagal: pesan terlihat dan retry tersedia; fungsi lain tetap dapat digunakan.
- Real API: header locale diterima; kode error/AI/email/metadata kategori dikonfirmasi oleh tim backend.
