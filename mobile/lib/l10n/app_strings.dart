import 'package:flutter/widgets.dart';
import '../core/localization/app_language.dart';
import 'generated/app_localizations.dart';

/// Bridge for existing shared widgets and validators. ARB files are the source
/// of translations; data entered by users must never be passed to this function.
final _catalogs = <String, AppLocalizations>{};
AppLocalizations _catalog(Locale locale) => _catalogs.putIfAbsent(
  locale.languageCode,
  () => lookupAppLocalizations(locale),
);
String tr(String source, [List<Object?> values = const []]) {
  final messages = _catalog(AppLanguage.instance.locale);
  switch (source) {
    case 'Zona waktu akun':
      return messages.profileTimezoneLabel;
    case 'Gunakan nama zona waktu seperti Asia/Jakarta atau UTC.':
      return messages.profileTimezoneInvalid;
    case 'Contoh: Asia/Jakarta, Asia/Makassar, Asia/Jayapura, atau UTC. Perubahan zona waktu memuat ulang tanggal dan ringkasan; histori tidak diubah.':
      return messages.profileTimezoneNotice;
    case 'Nomor WhatsApp belum dapat disimpan.':
      return messages.profilePhoneUnavailable;
    case 'Periksa nama, kota, dan zona waktu profil.':
      return messages.profileInvalidInput;
    case 'Batas hari ini':
      return messages.companionTodayLimit;
    case 'Sisa hari ini':
      return messages.companionRemainingToday;
    case 'Pencarian lokasi tidak memakai kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.':
      return messages.foodNearbyQuotaNote;
    // Catatan dari GET /api/v1/food/recommendations.
    case 'Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan.':
      return messages.foodPriceNotice;
    // Deskripsi saluran notifikasi Android untuk pengingat.
    case 'Notifikasi untuk pengingat yang kamu buat di Rencana.':
      return messages.reminderChannelDescription;
    // Daftar Tagihan di layar Rencana.
    case 'Terlambat':
      return messages.billGroupOverdue;
    case '7 hari ke depan':
      return messages.billGroupSoon;
    case 'Nanti':
      return messages.billGroupLater;
    case 'Sudah lunas ({p0})':
      return messages.billPaidSection(_argument(values, 0));
    case 'Dibayar {p0}':
      return messages.billPaidOn(_argument(values, 0));
    case 'Semua tagihan sudah lunas':
      return messages.billAllPaid;
    case 'Bayar lebih awal?':
      return messages.billPayEarlyTitle;
    case 'Tagihan ini baru jatuh tempo {p0}.':
      return messages.billNotDueYet(_argument(values, 0));
    case 'Tagihan berikutnya jatuh tempo {p0} akan dibuat otomatis.':
      return messages.billNextCreated(_argument(values, 0));
    case 'Tagihan berikutnya':
      return messages.billNextLabel;
    // Kode email 6 digit untuk verifikasi dan reset kata sandi.
    case 'Kode verifikasi':
      return messages.authCodeVerifyLabel;
    case 'Kode pemulihan':
      return messages.authCodeResetLabel;
    case '6 digit dari email':
      return messages.authCodeHint;
    case 'Masukkan 6 digit kode dari email.':
      return messages.authCodeInvalid;
    case 'Kode tidak valid atau sudah berakhir.':
      return messages.authCodeRejected;
    case 'Kirim ulang kode':
      return messages.authCodeResend;
    case 'Kode baru telah dikirim.':
      return messages.authCodeResent;
    case 'Saya Punya Kode':
      return messages.authHaveResetCode;
    case 'Kami mengirim kode 6 digit ke {p0}. Masukkan kode itu di bawah. Kode berlaku 15 menit.':
      return messages.authVerifyCodeIntro(_argument(values, 0));
    case 'Masukkan kode 6 digit yang dikirim ke {p0}, lalu buat kata sandi baru.':
      return messages.authResetCodeIntro(_argument(values, 0));
    case "1 hari sebelumnya":
      return messages.message000;
    case "1 jam sebelumnya":
      return messages.message001;
    case "15 menit sebelumnya":
      return messages.message002;
    case "7 hari terakhir · pengeluaran tercatat":
      return messages.message003;
    case "15–128 karakter, minimal 1 huruf kapital (A–Z) dan 1 simbol, tanpa spasi.":
      return messages.message004;
    case "Access token disimpan di memori. Jika memilih Ingat saya, refresh token disimpan melalui penyimpanan aman perangkat.\n\nChat personal memerlukan sesi akun. Jangan membagikan kata sandi atau kode verifikasi di chat.\n\nPengelolaan izin, kebijakan privasi, dan penghapusan akun belum tersedia pada tahap ini.":
      return messages.message005;
    case "Ada kewajiban yang jatuh temponya melewati akhir periode. Ketuk kewajiban tersebut untuk memperbaikinya.":
      return messages.message006;
    case "Ada yang bisa kubantu?":
      return messages.message007;
    case "Akhir periode":
      return messages.message008;
    case "Akun dan preferensi RANTAU+.":
      return messages.message009;
    case "Akunmu aktif. Lanjutkan masuk untuk menyiapkan keuangan.":
      return messages.message010;
    case "Alamat belum tersedia":
      return messages.message011;
    case "Alokasi Melebihi Saldo":
      return messages.message012;
    case "Aman":
      return messages.message013;
    case "Anggaran maksimal":
      return messages.message014;
    case "Angka dihitung oleh sistem. Pelunasan tagihan tidak dihitung dua kali dalam belanja harian.":
      return messages.message015;
    case "Apa itu Financial Runway?":
      return messages.message016;
    case "Area pencarian":
      return messages.message017;
    case "Atur Keuangan":
      return messages.message018;
    case "Atur Periode Keuangan":
      return messages.message019;
    case "Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi.":
      return messages.message020;
    case "Atur periode":
      return messages.message021;
    case "Atur periode keuangan terlebih dahulu.":
      return messages.message022;
    case "Atur saldo aktual dan periode untuk melihat ringkasan keuangan.":
      return messages.message023;
    case "Atur ulang periode":
      return messages.message024;
    case "Bahasa":
      return messages.message025;
    case "Bahasa Indonesia":
      return messages.message026;
    case "Batal":
      return messages.message027;
    case "Batas Harian":
      return messages.message028;
    case "Batas hari ini: {p0}":
      return messages.message029(_argument(values, 0));
    case "Batas harian":
      return messages.message030;
    case "Batas harian baru":
      return messages.message031;
    case "Belum":
      return messages.message032;
    case "Belum Dapat Melanjutkan":
      return messages.message033;
    case "Belum Lunas":
      return messages.message034;
    case "Belum ada data pengeluaran.":
      return messages.message035;
    case "Belum ada kategori untuk jenis transaksi ini.":
      return messages.message036;
    case "Belum ada kewajiban yang belum lunas.":
      return messages.message037;
    case "Belum ada kewajiban. Tambahkan tagihan yang belum dibayar, atau lanjutkan jika memang tidak ada.":
      return messages.message038;
    case "Belum ada kewajiban. Tambahkan tagihan yang perlu disisihkan.":
      return messages.message039;
    case "Belum ada pengeluaran hari ini.":
      return messages.message040;
    case "Belum ada pengingat selesai":
      return messages.message041;
    case "Belum ada pengingat, nih!":
      return messages.message042;
    case "Belum ada rekomendasi":
      return messages.message043;
    case "Belum ada tagihan, nih!":
      return messages.message044;
    case "Belum ada transaksi, nih!":
      return messages.message045;
    case "Belum berhasil masuk. Silakan coba lagi.":
      return messages.message046;
    case "Belum bisa terhubung":
      return messages.message047;
    case "Belum cukup data":
      return messages.message048;
    case "Belum cukup riwayat pengeluaran.":
      return messages.message049;
    case "Belum cukup sampai pemasukan berikutnya.":
      return messages.message050;
    case "Belum lunas":
      return messages.message051;
    case "Belum punya akun?":
      return messages.message052;
    case "Belum punya akun? Daftar":
      return messages.message053;
    case "Belum tersedia":
      return messages.message054;
    case "Beranda":
      return messages.message055;
    case "Berapa Safe-to-Spend saya?":
      return messages.message056;
    case "Berapa Saldo Awalmu?":
      return messages.message057;
    case "Berapa batas belanjaku hari ini?":
      return messages.message058;
    case "Berhasil dicatat!":
      return messages.message059;
    case "Berhasil diperbarui!":
      return messages.message060;
    case "Berisiko":
      return messages.message061;
    case "Boleh gunakan lokasimu?":
      return messages.message062;
    case "Buang perubahan?":
      return messages.message063;
    case "Buat Akunmu!":
      return messages.message064;
    case "Buat kata sandi baru":
      return messages.message065;
    case "Buat pengingat supaya tidak lupa.":
      return messages.message066;
    case "Buat pengingat untuk kehidupan rantau.":
      return messages.message067;
    case "Buka AI Companion":
      return messages.message068;
    case "Buka Financial Setup":
      return messages.message069;
    case "Buka Pengaturan":
      return messages.message070;
    case "Buka Rute di Maps":
      return messages.message071;
    case "Butuh teman diskusi?":
      return messages.message072;
    case "Cari":
      return messages.message073;
    case "Cari Resto":
      return messages.message074;
    case "Cari makanan atau tempat":
      return messages.message075;
    case "Cari transaksi atau nominal…":
      return messages.message076;
    case "Cari, filter, dan pantau aktivitas uangmu.":
      return messages.message077;
    case "Cash, bank, dan e-wallet digabung":
      return messages.message078;
    case "Catat":
      return messages.message079;
    case "Catat Transaksi":
      return messages.message080;
    case "Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.":
      return messages.message081;
    case "Catat pengeluaran untuk memperoleh estimasi ketahanan dana.":
      return messages.message082;
    case "Catat saldo aktual":
      return messages.message083;
    case "Catat tagihan agar tidak kelewat.":
      return messages.message084;
    case "Catat tagihanmu supaya tidak lupa.":
      return messages.message085;
    case "Catatan":
      return messages.message086;
    case "Catatan (opsional)":
      return messages.message087;
    case "Catatan keuanganmu telah diperbarui.":
      return messages.message088;
    case "Catatan maksimal 200 karakter tanpa karakter kosong.":
      return messages.message089;
    case "Catatan maksimal 200 karakter.":
      return messages.message090;
    case "Cek jadwal dan selesaikan pembayaran.":
      return messages.message091;
    case "Cek tempat makan sesuai anggaran di sekitarmu.":
      return messages.message092;
    case "Coba Lagi":
      return messages.message093;
    case "Coba Tanyakan":
      return messages.message094;
    case "Coba area lain, ubah pencarian, atau sesuaikan anggaran.":
      return messages.message095;
    case "Coba kata pencarian atau filter lainnya.":
      return messages.message096;
    case "Coba lagi":
      return messages.message097;
    case "Coba nominal lain":
      return messages.message098;
    case "Coba simulasi belanja":
      return messages.message099;
    case "Contoh: Bayar Uang Kos":
      return messages.message100;
    case "Contoh: Kampus B UNAIR, Surabaya":
      return messages.message101;
    case "Contoh: Pembayaran via transfer bank":
      return messages.message102;
    case "Contoh: Tagihan Kos":
      return messages.message103;
    case "Contoh: Uang kos":
      return messages.message104;
    case "Contoh: makan siang di kantin":
      return messages.message105;
    case "Cukup {p0} hari · target {p1} hari":
      return messages.message106(
        _argument(values, 0),
        _argument(values, 1),
        _count(values, 0),
        _count(values, 1),
      );
    case "Daftar":
      return messages.message107;
    case "Daftar Tagihan":
      return messages.message108;
    case "Dana Cadangan":
      return messages.message109;
    case "Dana Tersedia":
      return messages.message110;
    case "Dana cadangan":
      return messages.message111;
    case "Dana diperkirakan cukup {p0} hari.":
      return messages.message112(_argument(values, 0), _count(values, 0));
    case "Dana diperkirakan mencukupi hingga akhir periode.":
      return messages.message113;
    case "Dana tersedia":
      return messages.message114;
    case "Dana tersedia masih negatif.":
      return messages.message115;
    case "Dana tersedia setelah belanja":
      return messages.message116;
    case "Dana tersedia {p0}. Kurangi kewajiban atau cadangan, atau periksa kembali saldo aktual.":
      return messages.message117(_argument(values, 0));
    case "Dana yang disisihkan":
      return messages.message118;
    case "Data dan sesi akan diperiksa kembali saat koneksi tersedia.":
      return messages.message119;
    case "Data demo · ":
      return messages.message120;
    case "Detail Tagihan":
      return messages.message121;
    case "Detail Tempat Makan":
      return messages.message122;
    case "Detail Transaksi":
      return messages.message123;
    case "Diperkirakan cukup sampai pemasukan berikutnya.":
      return messages.message124;
    case "Durasi perencanaan":
      return messages.message125;
    case "Edit Profil":
      return messages.message126;
    case "Edit Transaksi":
      return messages.message127;
    case "Email (tidak dapat diubah)":
      return messages.message128;
    case "Email Terverifikasi":
      return messages.message129;
    case "Email wajib diisi.":
      return messages.message130;
    case "English · segera hadir":
      return messages.message131;
    case "Estimasi Simulasi":
      return messages.message132;
    case "Estimasi ketahanan dana berdasarkan transaksi.":
      return messages.message133;
    case "Filter kategori":
      return messages.message134;
    case "Form belum tersedia.":
      return messages.message135;
    case "Foto pada preview lokal":
      return messages.message136;
    case "Gagal memuat jawaban.":
      return messages.message137;
    case "Gagal terhubung. Coba lagi.":
      return messages.message138;
    case "Gagal terhubung. Periksa koneksi lalu coba lagi.":
      return messages.message139;
    case "Ganti Kata Sandi Baru":
      return messages.message140;
    case "Ganti ke area manual":
      return messages.message141;
    case "Grafik Pengeluaran":
      return messages.message142;
    case "Gunakan email lain":
      return messages.message143;
    case "Gunakan foto contoh Figma":
      return messages.message144;
    case "Gunakan inisial nama":
      return messages.message145;
    case "Gunakan kata sandi baru untuk masuk kembali.":
      return messages.message146;
    case "Gunakan lokasi perangkat":
      return messages.message147;
    case "Gunakan minimal 8 karakter.":
      return messages.message148;
    case "Gunakan nominal rupiah bulat, maksimal 15 digit, tanpa nilai negatif.":
      return messages.message149;
    case "Halaman riwayat tidak valid. Coba lagi.":
      return messages.message150;
    case "Halaman {p0} belum tersedia.":
      return messages.message151(_argument(values, 0));
    case "Halo, Teman Rantau":
      return messages.message152;
    case "Halo, {p0}":
      return messages.message153(_argument(values, 0));
    case "Hapus":
      return messages.message154;
    case "Hapus Filter":
      return messages.message155;
    case "Hapus Pengingat":
      return messages.message156;
    case "Hapus Tagihan":
      return messages.message157;
    case "Hapus Transaksi":
      return messages.message158;
    case "Hapus kewajiban {p0}":
      return messages.message159(_argument(values, 0));
    case "Hapus kewajiban?":
      return messages.message160;
    case "Hapus pengingat?":
      return messages.message161;
    case "Hapus tagihan?":
      return messages.message162;
    case "Hapus transaksi?":
      return messages.message163;
    case "Hapus {p0}":
      return messages.message164(_argument(values, 0));
    case "Harga belum tersedia":
      return messages.message165;
    case "Hari ini":
      return messages.message166;
    case "Histori Transaksi":
      return messages.message167;
    case "Hitung":
      return messages.message168;
    case "Ikuti tanggal pemasukan":
      return messages.message169;
    case "Ilustrasi desain · bukan foto tempat ini":
      return messages.message170;
    case "Informasi dari Google Maps dapat berubah.":
      return messages.message171;
    case "Informasi perlindungan data":
      return messages.message172;
    case "Ingat saya":
      return messages.message173;
    case "Ingatkan":
      return messages.message174;
    case "Ingatkan tepat waktu":
      return messages.message175;
    case "Ingatkan {p0} menit sebelumnya":
      return messages.message176(_argument(values, 0), _count(values, 0));
    case "Ini hanya simulasi. Perilaku belanja aktual akan menentukan hasil. Tidak ada transaksi yang disimpan.":
      return messages.message177;
    case "Ini transaksi pelunasan tagihan. Hanya catatan yang dapat diubah; transaksi tidak dapat dihapus.":
      return messages.message178;
    case "Insight keuangan mingguan":
      return messages.message179;
    case "Isi Financial Setup untuk melihat dana tersedia dan batas harian.":
      return messages.message180;
    case "Isi judul pengingat, maksimal 100 karakter.":
      return messages.message181;
    case "Isi judul tagihan, maksimal 100 karakter.":
      return messages.message182;
    case "Isi nama (maksimal 100 karakter).":
      return messages.message183;
    case "Isi nama area antara 2–120 karakter.":
      return messages.message184;
    case "Isian belum disimpan. Kamu dapat melanjutkan pengaturan sekarang.":
      return messages.message185;
    case "Izin lokasi belum diberikan. Kamu tetap bisa mencari dengan memilih area secara manual.":
      return messages.message186;
    case "Izin lokasi dinonaktifkan. Kamu bisa mengubahnya di pengaturan atau memilih area secara manual.":
      return messages.message187;
    case "Izinkan Lokasi":
      return messages.message188;
    case "Jadwal dan aktivitas yang perlu diingat.":
      return messages.message189;
    case "Jangan Dihitung Dua Kali":
      return messages.message190;
    case "Jangan sampai lupa kebutuhan wajib.":
      return messages.message191;
    case "Jarak dari lokasi":
      return messages.message192;
    case "Jatuh Tempo":
      return messages.message193;
    case "Jatuh tempo ":
      return messages.message194;
    case "Jatuh tempo (opsional)":
      return messages.message195;
    case "Jatuh tempo harus pada atau sebelum akhir periode.":
      return messages.message196;
    case "Jatuh tempo kewajiban":
      return messages.message197;
    case "Jatuh tempo tagihan":
      return messages.message198;
    case "Jatuh tempo {p0}":
      return messages.message199(_argument(values, 0));
    case "Jawaban Rantau":
      return messages.message200;
    case "Jika alamat ini terdaftar, instruksi pemulihan akan dikirim. Periksa kotak masuk dan folder spam.":
      return messages.message201;
    case "Jika belanja {p0} per hari":
      return messages.message202(_argument(values, 0));
    case "Jika belum tahu tanggal pemasukan, akhir periode mengikuti durasi yang dipilih.":
      return messages.message203;
    case "Jika pemasukan tidak teratur, tentukan berapa hari uangmu ingin bertahan.":
      return messages.message204;
    case "Jika {p0} terdaftar, token reset sudah dikirim ke email itu. Token berlaku 30 menit.":
      return messages.message205(_argument(values, 0));
    case "Judul":
      return messages.message206;
    case "Jumlah kewajiban dan cadangan melebihi dana yang tersedia.":
      return messages.message207;
    case "Jumlahkan sisa cash, bank, dan e-wallet. Jangan masukkan uang yang sudah dibelanjakan.":
      return messages.message208;
    case "Kalau beli Rp":
      return messages.message209;
    case "Kalau beli barang Rp300 ribu, uangku masih cukup?":
      return messages.message210;
    case "Kata Sandi":
      return messages.message211;
    case "Kata Sandi Baru":
      return messages.message212;
    case "Kata Sandi Diperbarui":
      return messages.message213;
    case "Kata sandi":
      return messages.message214;
    case "Kata sandi baru":
      return messages.message215;
    case "Kata sandi belum sama.":
      return messages.message216;
    case "Kata sandi diperbarui. Masuk dengan kata sandi baru.":
      return messages.message217;
    case "Kata sandi maksimal 128 karakter.":
      return messages.message218;
    case "Kata sandi minimal 15 karakter.":
      return messages.message219;
    case "Kata sandi tidak boleh mengandung spasi.":
      return messages.message220;
    case "Kata sandi wajib diisi.":
      return messages.message221;
    case "Kategori":
      return messages.message222;
    case "Kategori belum dapat dimuat. Coba lagi.":
      return messages.message223;
    case "Kategori dipilih":
      return messages.message224;
    case "Kebutuhan Harian":
      return messages.message225;
    case "Keluar":
      return messages.message226;
    case "Keluar dari pengaturan?":
      return messages.message227;
    case "Kembali":
      return messages.message228;
    case "Kembali ke Login":
      return messages.message229;
    case "Kesehatan":
      return messages.message230;
    case "Ketahanan Dana Tetap":
      return messages.message231;
    case "Keuangan":
      return messages.message232;
    case "Kewajiban":
      return messages.message233;
    case "Kewajiban & Dana Cadangan":
      return messages.message234;
    case "Kewajiban Rutin":
      return messages.message235;
    case "Kewajiban Terdekat":
      return messages.message236;
    case "Kewajiban belum dibayar":
      return messages.message237;
    case "Kewajiban utama":
      return messages.message238;
    case "Kewajiban yang sudah dibayar tidak perlu dicadangkan lagi.":
      return messages.message239;
    case "Kewajiban {p0}":
      return messages.message240(_argument(values, 0));
    case "Kirim":
      return messages.message241;
    case "Kirim pesan":
      return messages.message242;
    case "Kirim token reset":
      return messages.message243;
    case "Kirim ulang dalam {p0} detik":
      return messages.message244(_argument(values, 0), _count(values, 0));
    case "Kirim ulang tautan":
      return messages.message245;
    case "Kirim ulang token":
      return messages.message246;
    case "Kisaran Harga":
      return messages.message247;
    case "Kisaran harga dari penyedia bukan harga per porsi. Periksa harga langsung di tempat. Data menu dan jarak belum tersedia.":
      return messages.message248;
    case "Kondisi keuangan":
      return messages.message249;
    case "Koneksi atau layanan AI sedang bermasalah. Data keuanganmu tetap tersimpan.":
      return messages.message250;
    case "Koneksi terlalu lama. Silakan coba lagi.":
      return messages.message251;
    case "Konfirmasi Kata Sandi":
      return messages.message252;
    case "Konfirmasi kata sandi baru":
      return messages.message253;
    case "Konfirmasi kata sandi berbeda.":
      return messages.message254;
    case "Konfirmasi kata sandi wajib diisi.":
      return messages.message255;
    case "Kota Perantauan":
      return messages.message256;
    case "Kota perantauan wajib diisi.":
      return messages.message257;
    case "Kuliah":
      return messages.message258;
    case "Lagi Nyari Makanan Murah?":
      return messages.message259;
    case "Lainnya":
      return messages.message260;
    case "Langkah {p0} dari 4":
      return messages.message261(_argument(values, 0));
    case "Lanjut":
      return messages.message262;
    case "Lanjut Mengisi":
      return messages.message263;
    case "Lanjutkan Mengisi":
      return messages.message264;
    case "Lanjutkan Pengaturan":
      return messages.message265;
    case "Layanan lokasi belum aktif. Aktifkan lokasi atau pilih area secara manual.":
      return messages.message266;
    case "Lebih Cepat Habis":
      return messages.message267;
    case "Lebih Lama {p0}":
      return messages.message268(_argument(values, 0));
    case "Lihat Safe-To-Spend":
      return messages.message269;
    case "Lihat Semuanya":
      return messages.message270;
    case "Lihat Simulasi":
      return messages.message271;
    case "Lihat dana tersedia dan batas harian sebelum menyimpan.":
      return messages.message272;
    case "Lihat demo":
      return messages.message273;
    case "Lihat detail →":
      return messages.message274;
    case "Lihat pratinjau":
      return messages.message275;
    case "Lihat rincian batas harianmu":
      return messages.message276;
    case "Lihat simulasi":
      return messages.message277;
    case "Logo Rantau+":
      return messages.message278;
    case "Lokasi belum berhasil diperoleh. Coba lagi atau pilih area secara manual.":
      return messages.message279;
    case "Lokasi digunakan untuk menemukan tempat makan terdekat. Kamu bisa memilih area secara manual.":
      return messages.message280;
    case "Lunas":
      return messages.message281;
    case "Lunas · ":
      return messages.message282;
    case "Lupa Kata Sandi?":
      return messages.message283;
    case "Lupa kata sandi":
      return messages.message284;
    case "Lupa kata sandi?":
      return messages.message285;
    case "Maksimal 200 karakter.":
      return messages.message286;
    case "Maksimal 50 kewajiban":
      return messages.message287;
    case "Masuk":
      return messages.message288;
    case "Masuk atau daftar":
      return messages.message289;
    case "Masuk dengan akun lain":
      return messages.message290;
    case "Masuk kembali untuk melanjutkan.":
      return messages.message291;
    case "Masuk untuk bertanya tentang kondisi keuanganmu.":
      return messages.message292;
    case "Masuk untuk melanjutkan rencana keuanganmu.":
      return messages.message293;
    case "Masuk untuk melihat profilmu":
      return messages.message294;
    case "Masuk untuk melihat rencanamu":
      return messages.message295;
    case "Masuk untuk melihat transaksimu":
      return messages.message296;
    case "Masukkan alamat email yang valid.":
      return messages.message297;
    case "Masukkan anggaran":
      return messages.message298;
    case "Masukkan anggaran lebih dari 0.":
      return messages.message299;
    case "Masukkan email akunmu. Kami akan mengirim instruksi untuk mengatur ulang kata sandi.":
      return messages.message300;
    case "Masukkan email akunmu. Kami akan mengirim token reset.":
      return messages.message301;
    case "Masukkan email yang valid.":
      return messages.message302;
    case "Masukkan jumlah sisa uang aktualmu saat ini, bukan total uang masuk bulan ini.":
      return messages.message303;
    case "Masukkan kata sandi":
      return messages.message304;
    case "Masukkan kata sandi.":
      return messages.message305;
    case "Masukkan nama kota yang valid, maksimal 100 karakter.":
      return messages.message306;
    case "Masukkan nominal":
      return messages.message307;
    case "Masukkan nominal lebih dari 0.":
      return messages.message308;
    case "Masukkan nominal lebih dari Rp0.":
      return messages.message309;
    case "Masukkan nominal rupiah yang valid.":
      return messages.message310;
    case "Masukkan nomor WhatsApp yang valid (8–15 digit).":
      return messages.message311;
    case "Masukkan tautan atau token pemulihan yang valid.":
      return messages.message312;
    case "Masukkan tautan atau token verifikasi yang valid.":
      return messages.message313;
    case "Masukkan token reset.":
      return messages.message314;
    case "Mau cek batas harian atau coba simulasi belanja?":
      return messages.message315;
    case "Memeriksa pengaturan keuangan":
      return messages.message316;
    case "Memeriksa pengaturan…":
      return messages.message317;
    case "Memproses":
      return messages.message318;
    case "Memproses…":
      return messages.message319;
    case "Memuat form":
      return messages.message320;
    case "Memuat jawaban":
      return messages.message321;
    case "Memuat keuangan":
      return messages.message322;
    case "Memuat sesi":
      return messages.message323;
    case "Memuat transaksi":
      return messages.message324;
    case "Memuat…":
      return messages.message325;
    case "Memulihkan sesi…":
      return messages.message326;
    case "Mendatang":
      return messages.message327;
    case "Mengambil informasi keuangan yang diperlukan.":
      return messages.message328;
    case "Mengambil lokasi…":
      return messages.message329;
    case "Mengikuti tanggal pemasukan":
      return messages.message330;
    case "Mengikuti tanggal pemasukan pada periode aktif.":
      return messages.message331;
    case "Menunggu jawaban AI":
      return messages.message332;
    case "Minimal 15 karakter":
      return messages.message333;
    case "Minimal 8 karakter":
      return messages.message334;
    case "Muat transaksi berikutnya":
      return messages.message335;
    case "Muat ulang ringkasan":
      return messages.message336;
    case "Mulai":
      return messages.message337;
    case "Mulai dari sisa uang yang benar-benar kamu miliki. Kami bantu mengatur agar cukup selama periode yang dipilih.":
      return messages.message338;
    case "Mulai perjalanan keuanganmu dengan akun baru.":
      return messages.message339;
    case "Mulai {p0}":
      return messages.message340(_argument(values, 0));
    case "Nama Kewajiban":
      return messages.message341;
    case "Nama Lengkap":
      return messages.message342;
    case "Nama akun belum dimuat · Coba lagi":
      return messages.message343;
    case "Nama kewajiban":
      return messages.message344;
    case "Nama kewajiban wajib diisi.":
      return messages.message345;
    case "Nama lengkap wajib diisi.":
      return messages.message346;
    case "Nama lengkapmu":
      return messages.message347;
    case "Nama maksimal 100 karakter.":
      return messages.message348;
    case "Nama mengandung karakter yang tidak valid.":
      return messages.message349;
    case "Nasi, warung, ayam geprek…":
      return messages.message350;
    case "Nominal":
      return messages.message351;
    case "Nominal Kewajiban":
      return messages.message352;
    case "Nominal dan kategori akan diperhitungkan otomatis.":
      return messages.message353;
    case "Nominal harus berupa rupiah bulat lebih dari 0.":
      return messages.message354;
    case "Nominal harus lebih dari Rp0.":
      return messages.message355;
    case "Nominal kewajiban":
      return messages.message356;
    case "Nominal simulasi":
      return messages.message357;
    case "Nominal wajib diisi, termasuk jika Rp0.":
      return messages.message358;
    case "Nomor WhatsApp (opsional)":
      return messages.message359;
    case "Notifikasi":
      return messages.message360;
    case "Panduan Rantau+ · {p0}":
      return messages.message361(_argument(values, 0));
    case "Pastikan informasi akun tetap akurat.":
      return messages.message362;
    case "Pemasukan":
      return messages.message363;
    case "Pemasukan berikutnya {p0} ({p1} hari lagi)":
      return messages.message364(
        _argument(values, 0),
        _argument(values, 1),
        _count(values, 1),
      );
    case "Pemasukan berikutnya {p0} hari lagi.":
      return messages.message365(_argument(values, 0), _count(values, 0));
    case "Pemasukan berikutnya {p0} · {p1} hari lagi":
      return messages.message366(
        _argument(values, 0),
        _argument(values, 1),
        _count(values, 1),
      );
    case "Pencarian maksimal 120 karakter.":
      return messages.message367;
    case "Pencarian menggunakan AI Rantau dan kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.":
      return messages.message368;
    case "Pencarian tempat makan belum tersedia.":
      return messages.message369;
    case "Pengaturan":
      return messages.message370;
    case "Pengeluaran":
      return messages.message371;
    case "Pengeluaran per Hari":
      return messages.message372;
    case "Pengeluaran wajib yang belum lunas.":
      return messages.message373;
    case "Pengingat":
      return messages.message374;
    case "Pengingat belum tersedia untuk disimpan saat ini.":
      return messages.message375;
    case "Pengingat harian":
      return messages.message376;
    case "Pengingat {p0} akan dihapus.":
      return messages.message377(_argument(values, 0));
    case "Pengulangan":
      return messages.message378;
    case "Penyimpanan preferensi belum tersedia dari server.":
      return messages.message379;
    case "Penyimpanan profil dan preferensi belum tersedia.":
      return messages.message380;
    case "Penyimpanan sesi belum dapat diakses. Silakan coba lagi.":
      return messages.message381;
    case "Penyimpanan sesi gagal diakses. Coba lagi.":
      return messages.message382;
    case "Perbarui nama dan data pribadi.":
      return messages.message383;
    case "Perhatikan pola belanjamu agar dana cukup sampai pemasukan berikutnya.":
      return messages.message384;
    case "Periksa Alokasi Dana":
      return messages.message385;
    case "Periksa Emailmu":
      return messages.message386;
    case "Periksa Safe-to-Spend":
      return messages.message387;
    case "Periksa angka sebelum mulai menggunakan RANTAU+.":
      return messages.message388;
    case "Periksa emailmu":
      return messages.message389;
    case "Periksa folder spam jika email belum terlihat. Jika sudah memiliki akun, pilih Masuk di bawah.":
      return messages.message390;
    case "Periksa kolom yang ditandai, lalu coba lagi.":
      return messages.message391;
    case "Periode Perencanaan":
      return messages.message392;
    case "Perkiraan aman untuk hari ini.":
      return messages.message393;
    case "Permintaan belum berhasil. Silakan coba lagi.":
      return messages.message394;
    case "Permintaan gagal. Coba lagi.":
      return messages.message395;
    case "Permintaan pendaftaran untuk {p0} telah diterima. Salin tautan verifikasi dari emailmu, lalu tempel di bawah.":
      return messages.message396(_argument(values, 0));
    case "Permintaan tautan verifikasi telah dikirim.":
      return messages.message397;
    case "Persetujuan diperlukan untuk melanjutkan.":
      return messages.message398;
    case "Pertanyaan maksimal 1000 karakter.":
      return messages.message399;
    case "Perubahan profil belum tersedia dari server. Data akun tetap bisa dilihat.":
      return messages.message400;
    case "Perubahan transaksi belum disimpan.":
      return messages.message401;
    case "Perubahan yang belum disimpan akan hilang.":
      return messages.message402;
    case "Pilih":
      return messages.message403;
    case "Pilih area secara manual":
      return messages.message404;
    case "Pilih jatuh tempo":
      return messages.message405;
    case "Pilih kategori":
      return messages.message406;
    case "Pilih kategori pengingat.":
      return messages.message407;
    case "Pilih kategori terlebih dahulu.":
      return messages.message408;
    case "Pilih pengingat yang kamu butuhkan.":
      return messages.message409;
    case "Pilih sumber pemasukan":
      return messages.message410;
    case "Pilih tanggal":
      return messages.message411;
    case "Pilih tanggal dan waktu yang belum lewat.":
      return messages.message412;
    case "Pilih tanggal jatuh tempo":
      return messages.message413;
    case "Pilih tanggal jatuh tempo.":
      return messages.message414;
    case "Pilih tanggal pada atau sebelum pemasukan.":
      return messages.message415;
    case "Pilih tanggal pemasukan":
      return messages.message416;
    case "Pilih tanggal pemasukan.":
      return messages.message417;
    case "Pilihan makan berdasarkan anggaran dan lokasi.":
      return messages.message418;
    case "Pola belanja saat ini berpotensi membuat dana habis sebelum target.":
      return messages.message419;
    case "Pola belanja saat ini diperkirakan cukup sampai pemasukan berikutnya.":
      return messages.message420;
    case "Pola belanjamu diperkirakan membuat dana cepat habis.":
      return messages.message421;
    case "Pratinjau":
      return messages.message422;
    case "Preferensi belum menjadwalkan notifikasi perangkat.":
      return messages.message423;
    case "Preferensi tersimpan pada preview ini. Notifikasi belum dijadwalkan.":
      return messages.message424;
    case "Privasi dan keamanan":
      return messages.message425;
    case "Profil":
      return messages.message426;
    case "Profil Saya":
      return messages.message427;
    case "Profil dan preferensi bersifat pribadi.":
      return messages.message428;
    case "Proyeksi saldo":
      return messages.message429;
    case "Proyeksi saldo akhir":
      return messages.message430;
    case "Proyeksi saldo setelah belanja":
      return messages.message431;
    case "Radius pencarian saat ini ditetapkan layanan: 2 km. Jarak tiap tempat belum tersedia.":
      return messages.message432;
    case "Rata-rata pengeluaran harian":
      return messages.message433;
    case "Rekomendasi Makan":
      return messages.message434;
    case "Rencana":
      return messages.message435;
    case "Rencana & Pengingat":
      return messages.message436;
    case "Rencana belanja per hari":
      return messages.message437;
    case "Rencanakan kebutuhan":
      return messages.message438;
    case "Rencanakan uang, ingat kewajiban, dan jalani hari dengan lebih tenang.":
      return messages.message439;
    case "Respons sesi tidak valid. Coba lagi.":
      return messages.message440;
    case "Respons simulasi tidak lengkap. Coba lagi.":
      return messages.message441;
    case "Rincian Hari Ini":
      return messages.message442;
    case "Rincian aktivitas yang telah dicatat.":
      return messages.message443;
    case "Rincian harian belum tersedia dari server.":
      return messages.message444;
    case "Rincian keuangan":
      return messages.message445;
    case "Rincian periode":
      return messages.message446;
    case "Ringkasan Keuanganmu":
      return messages.message447;
    case "Ringkasan demo gagal dimuat.":
      return messages.message448;
    case "Ringkasan gagal dimuat. Periksa koneksi ke backend.":
      return messages.message449;
    case "Ringkasan keuangan":
      return messages.message450;
    case "Riwayat Transaksi":
      return messages.message451;
    case "Riwayat transaksi bersifat pribadi.":
      return messages.message452;
    case "Runway Saat Ini":
      return messages.message453;
    case "Runway Simulasi":
      return messages.message454;
    case "Runway berkurang {p0} dari kondisi saat ini.":
      return messages.message455(_argument(values, 0));
    case "Runway simulasi: {p0} hari. {p1}":
      return messages.message456(
        _argument(values, 0),
        _argument(values, 1),
        _count(values, 0),
      );
    case "Saldo Aktual":
      return messages.message457;
    case "Saldo Awal":
      return messages.message458;
    case "Saldo awal":
      return messages.message459;
    case "Saldo dan pemasukan":
      return messages.message460;
    case "Satu Saldo Gabungan":
      return messages.message461;
    case "Saya Punya Tautan Pemulihan":
      return messages.message462;
    case "Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.":
      return messages.message463;
    case "Sebelumnya":
      return messages.message464;
    case "Sedang buka":
      return messages.message465;
    case "Sedang menyiapkan jawaban...":
      return messages.message466;
    case "Sedang tutup":
      return messages.message467;
    case "Segera hadir":
      return messages.message468;
    case "Sekali Bayar":
      return messages.message469;
    case "Selamat Datang Kembali":
      return messages.message470;
    case "Selamat datang kembali":
      return messages.message471;
    case "Selesai":
      return messages.message472;
    case "Selesaikan":
      return messages.message473;
    case "Selisih":
      return messages.message474;
    case "Sembunyikan kata sandi":
      return messages.message475;
    case "Semua":
      return messages.message476;
    case "Semua kategori":
      return messages.message477;
    case "Sertakan minimal 1 huruf kapital (A–Z).":
      return messages.message478;
    case "Sertakan minimal 1 simbol, misalnya !, @, #, atau %.":
      return messages.message479;
    case "Sesi belum dapat disimpan dengan aman. Coba lagi.":
      return messages.message480;
    case "Sesi berakhir. Masuk kembali untuk melanjutkan.":
      return messages.message481;
    case "Sesi lokal sudah dihapus. Pencabutan sesi server belum dapat dikonfirmasi.":
      return messages.message482;
    case "Sesuaikan Dengan Kondisimu":
      return messages.message483;
    case "Sesuaikan pencarian dengan sisa uangmu.":
      return messages.message484;
    case "Sesuaikan pengalaman aplikasi.":
      return messages.message485;
    case "Setiap Bulan":
      return messages.message486;
    case "Setiap Minggu":
      return messages.message487;
    case "Setiap bulan":
      return messages.message488;
    case "Setiap minggu":
      return messages.message489;
    case "Siapkan Keuanganmu":
      return messages.message490;
    case "Siapkan keuanganmu dulu":
      return messages.message491;
    case "Silakan coba lagi.":
      return messages.message492;
    case "Simpan":
      return messages.message493;
    case "Simpan & Mulai":
      return messages.message494;
    case "Simpan Kata Sandi":
      return messages.message495;
    case "Simpan Kewajiban":
      return messages.message496;
    case "Simpan Perubahan":
      return messages.message497;
    case "Simpan Preferensi":
      return messages.message498;
    case "Simpan kata sandi baru":
      return messages.message499;
    case "Simpan pengaturan":
      return messages.message500;
    case "Simulasi":
      return messages.message501;
    case "Simulasi Hemat":
      return messages.message502;
    case "Simulasi tidak menyimpan transaksi.":
      return messages.message503;
    case "Sisa Aman Hari Ini":
      return messages.message504;
    case "Sisa dana gabungan":
      return messages.message505;
    case "Sisa hari ini: {p0}":
      return messages.message506(_argument(values, 0));
    case "Sisa harian":
      return messages.message507;
    case "Sisa waktu hingga pemasukan":
      return messages.message508;
    case "Sisihkan kebutuhan yang wajib dibayar terlebih dahulu.":
      return messages.message509;
    case "Status keuangan":
      return messages.message510;
    case "Status {p0}":
      return messages.message511(_argument(values, 0));
    case "Sudah membayar tagihan?":
      return messages.message512;
    case "Sudah punya akun?":
      return messages.message513;
    case "Sudah punya akun? Masuk":
      return messages.message514;
    case "Sudah terverifikasi? Masuk":
      return messages.message515;
    case "Sumber Pemasukan":
      return messages.message516;
    case "Sumber: Google Maps":
      return messages.message517;
    case "Sumber: {p0}":
      return messages.message518(_argument(values, 0));
    case "Tagihan Aktif":
      return messages.message519;
    case "Tagihan dan dana cadangan":
      return messages.message520;
    case "Tagihan dan pengingat bersifat pribadi.":
      return messages.message521;
    case "Tagihan mendekati jatuh tempo":
      return messages.message522;
    case "Tagihan {p0} akan dihapus. Dana tersedia akan diperbarui.":
      return messages.message523(_argument(values, 0));
    case "Tagihan {p0} akan dihapus. Transaksi pelunasannya tetap ada di riwayat.":
      return messages.message524(_argument(values, 0));
    case "Tambah Kewajiban":
      return messages.message525;
    case "Tambah Pengingat":
      return messages.message526;
    case "Tambah Tagihan":
      return messages.message527;
    case "Tambah kewajiban":
      return messages.message528;
    case "Tambah riwayat pengeluaran agar sistem bisa mengestimasi rata-rata belanjamu.":
      return messages.message529;
    case "Tampilan":
      return messages.message530;
    case "Tampilkan kata sandi":
      return messages.message531;
    case "Tandai Lunas":
      return messages.message532;
    case "Tandai Selesai":
      return messages.message533;
    case "Tanggal":
      return messages.message534;
    case "Tanggal akun belum dapat dimuat.":
      return messages.message535;
    case "Tanggal harus setelah hari ini.":
      return messages.message536;
    case "Tanggal pemasukan berikutnya":
      return messages.message537;
    case "Tanggal pemasukan berikutnya (opsional)":
      return messages.message538;
    case "Tanggal pengingat":
      return messages.message539;
    case "Tanggal tidak boleh di masa depan.":
      return messages.message540;
    case "Tanggal transaksi":
      return messages.message541;
    case "Tanya AI":
      return messages.message542;
    case "Tanya AI Rantau tentang kondisi uangmu.":
      return messages.message543;
    case "Tanya kondisi uangmu atau cari cara mengatur pengeluaran dengan lebih tenang.":
      return messages.message544;
    case "Tanyakan sesuatu...":
      return messages.message545;
    case "Tanyakan tentang uang dan kebutuhanmu.":
      return messages.message546;
    case "Tautan atau token pemulihan":
      return messages.message547;
    case "Tautan atau token verifikasi":
      return messages.message548;
    case "Tautan belum dapat dibuka. Coba lagi.":
      return messages.message549;
    case "Tautan tempat belum tersedia.":
      return messages.message550;
    case "Telah digunakan: {p0}":
      return messages.message551(_argument(values, 0));
    case "Teman Perjalanan\nFinansialmu.":
      return messages.message552;
    case "Tempel tautan dari email":
      return messages.message553;
    case "Tempel tautan dari email, lalu buat kata sandi baru.":
      return messages.message554;
    case "Tepat waktu":
      return messages.message555;
    case "Terang (Light Mode)":
      return messages.message556;
    case "Terlewat {p0} hari":
      return messages.message557(_argument(values, 0), _count(values, 0));
    case "Termasuk transaksi pelunasan tagihan; berbeda dari perhitungan belanja harian.":
      return messages.message558;
    case "Terpakai hari ini":
      return messages.message559;
    case "Tidak ada catatan":
      return messages.message560;
    case "Tidak ada tagihan pada filter ini":
      return messages.message561;
    case "Tidak dapat terhubung. Periksa koneksi lalu coba lagi.":
      return messages.message562;
    case "Tinggalkan":
      return messages.message563;
    case "Tinggalkan isian?":
      return messages.message564;
    case "Tulis pertanyaan":
      return messages.message565;
    case "Tulis pertanyaan terlebih dahulu.":
      return messages.message566;
    case "Tutup":
      return messages.message567;
    case "Tutup chat":
      return messages.message568;
    case "Transaksi":
      return messages.message569;
    case "Transaksi Tersimpan":
      return messages.message570;
    case "Transaksi pelunasan tagihan hanya dapat diubah catatannya.":
      return messages.message571;
    case "Transaksi tidak ditemukan":
      return messages.message572;
    case "Transaksi {p0} sebesar {p1} akan dihapus. Dana tersedia ikut dihitung ulang.":
      return messages.message573(_argument(values, 0), _argument(values, 1));
    case "Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.":
      return messages.message574;
    case "Ubah Alokasi":
      return messages.message575;
    case "Ubah Kewajiban":
      return messages.message576;
    case "Ubah foto profil":
      return messages.message577;
    case "Ulangi kata sandi":
      return messages.message578;
    case "Unggah foto belum tersedia dari server.":
      return messages.message579;
    case "Verifikasi & Masuk":
      return messages.message580;
    case "Waktu":
      return messages.message581;
    case "Waktu pengingat sudah lewat. Pilih jeda yang lebih singkat.":
      return messages.message582;
    case "Waspada":
      return messages.message583;
    case "Ya, Buang":
      return messages.message584;
    case "Ya, Hapus":
      return messages.message585;
    case "Ya, Keluar":
      return messages.message586;
    case "Ya, Sudah Lunas":
      return messages.message587;
    case "Yakin Untuk Keluar Dari Akun?":
      return messages.message588;
    case "Yuk, lihat kondisi keuanganmu hari ini.":
      return messages.message589;
    case "Token baru dikirim.":
      return messages.message590;
    case "Token reset":
      return messages.message591;
    case "hari":
      return messages.message592;
    case "bulan":
      return messages.message593;
    case "{p0} hari":
      return messages.message594(_argument(values, 0), _count(values, 0));
    case "{p0} hari lagi":
      return messages.message595(_argument(values, 0), _count(values, 0));
    case "{p0} hari tersisa":
      return messages.message596(_argument(values, 0), _count(values, 0));
    case "{p0} detik":
      return messages.message597(_argument(values, 0), _count(values, 0));
    case "{p0} menit sebelumnya":
      return messages.message598(_argument(values, 0), _count(values, 0));
    case "{p0}/hari":
      return messages.message599(_argument(values, 0));
    case "{p0} ÷ {p1} per hari":
      return messages.message600(_argument(values, 0), _argument(values, 1));
    case "{p0} telah digunakan dari {p1}":
      return messages.message601(_argument(values, 0), _argument(values, 1));
    case "{p0} hari, mulai {p1}":
      return messages.message602(
        _argument(values, 0),
        _argument(values, 1),
        _count(values, 0),
      );
    case "Tips AI Companion":
      return messages.message603;
    case "{p0} akan dikeluarkan dari rencana ini.":
      return messages.message604(_argument(values, 0));
    case "{p0} hari hingga pemasukan berikutnya.":
      return messages.message605(_argument(values, 0), _count(values, 0));
    case "{p0} hari sampai pemasukan":
      return messages.message606(_argument(values, 0), _count(values, 0));
    case "{p0} {p1} akan menjadi pengeluaran dan tidak lagi mengurangi dana tersedia sebagai kewajiban tertunda.":
      return messages.message607(_argument(values, 0), _argument(values, 1));
    case "{p0} {p1} {p2} di riwayat. Ringkasan keuangan telah diperbarui oleh sistem.":
      return messages.message608(
        _argument(values, 0),
        _argument(values, 1),
        _argument(values, 2),
      );
    case "Bahasa mengikuti perangkat":
      return messages.message609;
    case "Bahasa tersimpan di perangkat ini.":
      return messages.message610;
    case "Bahasa berubah, tetapi belum dapat disimpan. Coba lagi.":
      return messages.message611;
    case "Mengikuti perangkat":
      return messages.message612;
    case "Email atau kata sandi tidak sesuai.":
      return messages.message613;
    case "Terlalu banyak permintaan. Coba lagi nanti.":
      return messages.message614;
    case "Tautan atau token sudah tidak valid.":
      return messages.message615;
    case "Layanan AI sedang tidak tersedia.":
      return messages.message616;
    case "ditambahkan":
      return messages.message617;
    case "diperbarui":
      return messages.message618;
    case "Makanan & Minuman":
      return messages.message619;
    case "Transportasi":
      return messages.message620;
    case "Belanja Kebutuhan":
      return messages.message621;
    case "Kos & Tempat Tinggal":
      return messages.message622;
    case "Internet & Pulsa":
      return messages.message623;
    case "Pendidikan":
      return messages.message624;
    case "Hiburan":
      return messages.message625;
    case "Tagihan":
      return messages.message626;
    case "Kiriman Orang Tua":
      return messages.message627;
    case "Beasiswa":
      return messages.message628;
    case "Gaji/Part-time":
      return messages.message629;
    case "nama@email.com":
      return messages.message630;
    default:
      return source;
  }
}

String _argument(List<Object?> values, int index) =>
    index < values.length ? (values[index]?.toString() ?? '') : '';
num _count(List<Object?> values, int index) =>
    (num.tryParse(_argument(values, index).replaceAll(',', '.')) ?? 0).abs();

/// Restrict matching to UI error channels, never account names, notes or chats.
final _serverErrorSources = <String, String>{};
String rememberApiError(String? code, String message) {
  final source = switch (code) {
    'INVALID_PROFILE' => 'Periksa nama, kota, dan zona waktu profil.',
    'INVALID_CREDENTIALS' => 'Email atau kata sandi tidak sesuai.',
    'INVALID_SESSION' ||
    'UNAUTHORIZED' => 'Sesi berakhir. Masuk kembali untuk melanjutkan.',
    'INVALID_TOKEN' => 'Kode tidak valid atau sudah berakhir.',
    'RATE_LIMITED' ||
    'CHAT_BUSY' => 'Terlalu banyak permintaan. Coba lagi nanti.',
    'COMPANION_UNAVAILABLE' ||
    'GUIDE_UNAVAILABLE' => 'Layanan AI sedang tidak tersedia.',
    'SETUP_REQUIRED' => 'Atur periode keuangan terlebih dahulu.',
    _ => message,
  };
  _serverErrorSources[message] = source;
  return message;
}

String localizeError(String message) {
  if (AppLanguage.instance.locale.languageCode == 'en' &&
      _serverErrorSources.containsKey(message)) {
    return tr(_serverErrorSources[message]!);
  }
  final known = tr(message);
  if (known != message) return known;
  final english = _catalog(const Locale('en'));
  if (message == english.message000) return tr("1 hari sebelumnya");
  if (message == english.message001) return tr("1 jam sebelumnya");
  if (message == english.message002) return tr("15 menit sebelumnya");
  if (message == english.message003) {
    return tr("7 hari terakhir · pengeluaran tercatat");
  }
  if (message == english.message004) {
    return tr(
      "15–128 karakter, minimal 1 huruf kapital (A–Z) dan 1 simbol, tanpa spasi.",
    );
  }
  if (message == english.message005) {
    return tr(
      "Access token disimpan di memori. Jika memilih Ingat saya, refresh token disimpan melalui penyimpanan aman perangkat.\n\nChat personal memerlukan sesi akun. Jangan membagikan kata sandi atau kode verifikasi di chat.\n\nPengelolaan izin, kebijakan privasi, dan penghapusan akun belum tersedia pada tahap ini.",
    );
  }
  if (message == english.message006) {
    return tr(
      "Ada kewajiban yang jatuh temponya melewati akhir periode. Ketuk kewajiban tersebut untuk memperbaikinya.",
    );
  }
  if (message == english.message007) return tr("Ada yang bisa kubantu?");
  if (message == english.message008) return tr("Akhir periode");
  if (message == english.message009) return tr("Akun dan preferensi RANTAU+.");
  if (message == english.message010) {
    return tr("Akunmu aktif. Lanjutkan masuk untuk menyiapkan keuangan.");
  }
  if (message == english.message011) return tr("Alamat belum tersedia");
  if (message == english.message012) return tr("Alokasi Melebihi Saldo");
  if (message == english.message013) return tr("Aman");
  if (message == english.message014) return tr("Anggaran maksimal");
  if (message == english.message015) {
    return tr(
      "Angka dihitung oleh sistem. Pelunasan tagihan tidak dihitung dua kali dalam belanja harian.",
    );
  }
  if (message == english.message016) return tr("Apa itu Financial Runway?");
  if (message == english.message017) return tr("Area pencarian");
  if (message == english.message018) return tr("Atur Keuangan");
  if (message == english.message019) return tr("Atur Periode Keuangan");
  if (message == english.message020) {
    return tr(
      "Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi.",
    );
  }
  if (message == english.message021) return tr("Atur periode");
  if (message == english.message022) {
    return tr("Atur periode keuangan terlebih dahulu.");
  }
  if (message == english.message023) {
    return tr(
      "Atur saldo aktual dan periode untuk melihat ringkasan keuangan.",
    );
  }
  if (message == english.message024) return tr("Atur ulang periode");
  if (message == english.message025) return tr("Bahasa");
  if (message == english.message026) return tr("Bahasa Indonesia");
  if (message == english.message027) return tr("Batal");
  if (message == english.message028) return tr("Batas Harian");
  if (message == english.message030) return tr("Batas harian");
  if (message == english.message031) return tr("Batas harian baru");
  if (message == english.message032) return tr("Belum");
  if (message == english.message033) return tr("Belum Dapat Melanjutkan");
  if (message == english.message034) return tr("Belum Lunas");
  if (message == english.message035) return tr("Belum ada data pengeluaran.");
  if (message == english.message036) {
    return tr("Belum ada kategori untuk jenis transaksi ini.");
  }
  if (message == english.message037) {
    return tr("Belum ada kewajiban yang belum lunas.");
  }
  if (message == english.message038) {
    return tr(
      "Belum ada kewajiban. Tambahkan tagihan yang belum dibayar, atau lanjutkan jika memang tidak ada.",
    );
  }
  if (message == english.message039) {
    return tr("Belum ada kewajiban. Tambahkan tagihan yang perlu disisihkan.");
  }
  if (message == english.message040) {
    return tr("Belum ada pengeluaran hari ini.");
  }
  if (message == english.message041) return tr("Belum ada pengingat selesai");
  if (message == english.message042) return tr("Belum ada pengingat, nih!");
  if (message == english.message043) return tr("Belum ada rekomendasi");
  if (message == english.message044) return tr("Belum ada tagihan, nih!");
  if (message == english.message045) return tr("Belum ada transaksi, nih!");
  if (message == english.message046) {
    return tr("Belum berhasil masuk. Silakan coba lagi.");
  }
  if (message == english.message047) return tr("Belum bisa terhubung");
  if (message == english.message048) return tr("Belum cukup data");
  if (message == english.message049) {
    return tr("Belum cukup riwayat pengeluaran.");
  }
  if (message == english.message050) {
    return tr("Belum cukup sampai pemasukan berikutnya.");
  }
  if (message == english.message051) return tr("Belum lunas");
  if (message == english.message052) return tr("Belum punya akun?");
  if (message == english.message053) return tr("Belum punya akun? Daftar");
  if (message == english.message054) return tr("Belum tersedia");
  if (message == english.message055) return tr("Beranda");
  if (message == english.message056) return tr("Berapa Safe-to-Spend saya?");
  if (message == english.message057) return tr("Berapa Saldo Awalmu?");
  if (message == english.message058) {
    return tr("Berapa batas belanjaku hari ini?");
  }
  if (message == english.message059) return tr("Berhasil dicatat!");
  if (message == english.message060) return tr("Berhasil diperbarui!");
  if (message == english.message061) return tr("Berisiko");
  if (message == english.message062) return tr("Boleh gunakan lokasimu?");
  if (message == english.message063) return tr("Buang perubahan?");
  if (message == english.message064) return tr("Buat Akunmu!");
  if (message == english.message065) return tr("Buat kata sandi baru");
  if (message == english.message066) {
    return tr("Buat pengingat supaya tidak lupa.");
  }
  if (message == english.message067) {
    return tr("Buat pengingat untuk kehidupan rantau.");
  }
  if (message == english.message068) return tr("Buka AI Companion");
  if (message == english.message069) return tr("Buka Financial Setup");
  if (message == english.message070) return tr("Buka Pengaturan");
  if (message == english.message071) return tr("Buka Rute di Maps");
  if (message == english.message072) return tr("Butuh teman diskusi?");
  if (message == english.message073) return tr("Cari");
  if (message == english.message074) return tr("Cari Resto");
  if (message == english.message075) return tr("Cari makanan atau tempat");
  if (message == english.message076) return tr("Cari transaksi atau nominal…");
  if (message == english.message077) {
    return tr("Cari, filter, dan pantau aktivitas uangmu.");
  }
  if (message == english.message078) {
    return tr("Cash, bank, dan e-wallet digabung");
  }
  if (message == english.message079) return tr("Catat");
  if (message == english.message080) return tr("Catat Transaksi");
  if (message == english.message081) {
    return tr(
      "Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.",
    );
  }
  if (message == english.message082) {
    return tr("Catat pengeluaran untuk memperoleh estimasi ketahanan dana.");
  }
  if (message == english.message083) return tr("Catat saldo aktual");
  if (message == english.message084) {
    return tr("Catat tagihan agar tidak kelewat.");
  }
  if (message == english.message085) {
    return tr("Catat tagihanmu supaya tidak lupa.");
  }
  if (message == english.message086) return tr("Catatan");
  if (message == english.message087) return tr("Catatan (opsional)");
  if (message == english.message088) {
    return tr("Catatan keuanganmu telah diperbarui.");
  }
  if (message == english.message089) {
    return tr("Catatan maksimal 200 karakter tanpa karakter kosong.");
  }
  if (message == english.message090) {
    return tr("Catatan maksimal 200 karakter.");
  }
  if (message == english.message091) {
    return tr("Cek jadwal dan selesaikan pembayaran.");
  }
  if (message == english.message092) {
    return tr("Cek tempat makan sesuai anggaran di sekitarmu.");
  }
  if (message == english.message093) return tr("Coba Lagi");
  if (message == english.message094) return tr("Coba Tanyakan");
  if (message == english.message095) {
    return tr("Coba area lain, ubah pencarian, atau sesuaikan anggaran.");
  }
  if (message == english.message096) {
    return tr("Coba kata pencarian atau filter lainnya.");
  }
  if (message == english.message097) return tr("Coba lagi");
  if (message == english.message098) return tr("Coba nominal lain");
  if (message == english.message099) return tr("Coba simulasi belanja");
  if (message == english.message100) return tr("Contoh: Bayar Uang Kos");
  if (message == english.message101) {
    return tr("Contoh: Kampus B UNAIR, Surabaya");
  }
  if (message == english.message102) {
    return tr("Contoh: Pembayaran via transfer bank");
  }
  if (message == english.message103) return tr("Contoh: Tagihan Kos");
  if (message == english.message104) return tr("Contoh: Uang kos");
  if (message == english.message105) return tr("Contoh: makan siang di kantin");
  if (message == english.message107) return tr("Daftar");
  if (message == english.message108) return tr("Daftar Tagihan");
  if (message == english.message109) return tr("Dana Cadangan");
  if (message == english.message110) return tr("Dana Tersedia");
  if (message == english.message111) return tr("Dana cadangan");
  if (message == english.message113) {
    return tr("Dana diperkirakan mencukupi hingga akhir periode.");
  }
  if (message == english.message114) return tr("Dana tersedia");
  if (message == english.message115) return tr("Dana tersedia masih negatif.");
  if (message == english.message116) return tr("Dana tersedia setelah belanja");
  if (message == english.message118) return tr("Dana yang disisihkan");
  if (message == english.message119) {
    return tr("Data dan sesi akan diperiksa kembali saat koneksi tersedia.");
  }
  if (message == english.message120) return tr("Data demo · ");
  if (message == english.message121) return tr("Detail Tagihan");
  if (message == english.message122) return tr("Detail Tempat Makan");
  if (message == english.message123) return tr("Detail Transaksi");
  if (message == english.message124) {
    return tr("Diperkirakan cukup sampai pemasukan berikutnya.");
  }
  if (message == english.message125) return tr("Durasi perencanaan");
  if (message == english.message126) return tr("Edit Profil");
  if (message == english.message127) return tr("Edit Transaksi");
  if (message == english.message128) return tr("Email (tidak dapat diubah)");
  if (message == english.message129) return tr("Email Terverifikasi");
  if (message == english.message130) return tr("Email wajib diisi.");
  if (message == english.message131) return tr("English · segera hadir");
  if (message == english.message132) return tr("Estimasi Simulasi");
  if (message == english.message133) {
    return tr("Estimasi ketahanan dana berdasarkan transaksi.");
  }
  if (message == english.message134) return tr("Filter kategori");
  if (message == english.message135) return tr("Form belum tersedia.");
  if (message == english.message136) return tr("Foto pada preview lokal");
  if (message == english.message137) return tr("Gagal memuat jawaban.");
  if (message == english.message138) return tr("Gagal terhubung. Coba lagi.");
  if (message == english.message139) {
    return tr("Gagal terhubung. Periksa koneksi lalu coba lagi.");
  }
  if (message == english.message140) return tr("Ganti Kata Sandi Baru");
  if (message == english.message141) return tr("Ganti ke area manual");
  if (message == english.message142) return tr("Grafik Pengeluaran");
  if (message == english.message143) return tr("Gunakan email lain");
  if (message == english.message144) return tr("Gunakan foto contoh Figma");
  if (message == english.message145) return tr("Gunakan inisial nama");
  if (message == english.message146) {
    return tr("Gunakan kata sandi baru untuk masuk kembali.");
  }
  if (message == english.message147) return tr("Gunakan lokasi perangkat");
  if (message == english.message148) return tr("Gunakan minimal 8 karakter.");
  if (message == english.message149) {
    return tr(
      "Gunakan nominal rupiah bulat, maksimal 15 digit, tanpa nilai negatif.",
    );
  }
  if (message == english.message150) {
    return tr("Halaman riwayat tidak valid. Coba lagi.");
  }
  if (message == english.message152) return tr("Halo, Teman Rantau");
  if (message == english.message154) return tr("Hapus");
  if (message == english.message155) return tr("Hapus Filter");
  if (message == english.message156) return tr("Hapus Pengingat");
  if (message == english.message157) return tr("Hapus Tagihan");
  if (message == english.message158) return tr("Hapus Transaksi");
  if (message == english.message160) return tr("Hapus kewajiban?");
  if (message == english.message161) return tr("Hapus pengingat?");
  if (message == english.message162) return tr("Hapus tagihan?");
  if (message == english.message163) return tr("Hapus transaksi?");
  if (message == english.message165) return tr("Harga belum tersedia");
  if (message == english.message166) return tr("Hari ini");
  if (message == english.message167) return tr("Histori Transaksi");
  if (message == english.message168) return tr("Hitung");
  if (message == english.message169) return tr("Ikuti tanggal pemasukan");
  if (message == english.message170) {
    return tr("Ilustrasi desain · bukan foto tempat ini");
  }
  if (message == english.message171) {
    return tr("Informasi dari Google Maps dapat berubah.");
  }
  if (message == english.message172) return tr("Informasi perlindungan data");
  if (message == english.message173) return tr("Ingat saya");
  if (message == english.message174) return tr("Ingatkan");
  if (message == english.message175) return tr("Ingatkan tepat waktu");
  if (message == english.message177) {
    return tr(
      "Ini hanya simulasi. Perilaku belanja aktual akan menentukan hasil. Tidak ada transaksi yang disimpan.",
    );
  }
  if (message == english.message178) {
    return tr(
      "Ini transaksi pelunasan tagihan. Hanya catatan yang dapat diubah; transaksi tidak dapat dihapus.",
    );
  }
  if (message == english.message179) return tr("Insight keuangan mingguan");
  if (message == english.message180) {
    return tr(
      "Isi Financial Setup untuk melihat dana tersedia dan batas harian.",
    );
  }
  if (message == english.message181) {
    return tr("Isi judul pengingat, maksimal 100 karakter.");
  }
  if (message == english.message182) {
    return tr("Isi judul tagihan, maksimal 100 karakter.");
  }
  if (message == english.message183) {
    return tr("Isi nama (maksimal 100 karakter).");
  }
  if (message == english.message184) {
    return tr("Isi nama area antara 2–120 karakter.");
  }
  if (message == english.message185) {
    return tr(
      "Isian belum disimpan. Kamu dapat melanjutkan pengaturan sekarang.",
    );
  }
  if (message == english.message186) {
    return tr(
      "Izin lokasi belum diberikan. Kamu tetap bisa mencari dengan memilih area secara manual.",
    );
  }
  if (message == english.message187) {
    return tr(
      "Izin lokasi dinonaktifkan. Kamu bisa mengubahnya di pengaturan atau memilih area secara manual.",
    );
  }
  if (message == english.message188) return tr("Izinkan Lokasi");
  if (message == english.message189) {
    return tr("Jadwal dan aktivitas yang perlu diingat.");
  }
  if (message == english.message190) return tr("Jangan Dihitung Dua Kali");
  if (message == english.message191) {
    return tr("Jangan sampai lupa kebutuhan wajib.");
  }
  if (message == english.message192) return tr("Jarak dari lokasi");
  if (message == english.message193) return tr("Jatuh Tempo");
  if (message == english.message194) return tr("Jatuh tempo ");
  if (message == english.message195) return tr("Jatuh tempo (opsional)");
  if (message == english.message196) {
    return tr("Jatuh tempo harus pada atau sebelum akhir periode.");
  }
  if (message == english.message197) return tr("Jatuh tempo kewajiban");
  if (message == english.message198) return tr("Jatuh tempo tagihan");
  if (message == english.message200) return tr("Jawaban Rantau");
  if (message == english.message201) {
    return tr(
      "Jika alamat ini terdaftar, instruksi pemulihan akan dikirim. Periksa kotak masuk dan folder spam.",
    );
  }
  if (message == english.message203) {
    return tr(
      "Jika belum tahu tanggal pemasukan, akhir periode mengikuti durasi yang dipilih.",
    );
  }
  if (message == english.message204) {
    return tr(
      "Jika pemasukan tidak teratur, tentukan berapa hari uangmu ingin bertahan.",
    );
  }
  if (message == english.message206) return tr("Judul");
  if (message == english.message207) {
    return tr("Jumlah kewajiban dan cadangan melebihi dana yang tersedia.");
  }
  if (message == english.message208) {
    return tr(
      "Jumlahkan sisa cash, bank, dan e-wallet. Jangan masukkan uang yang sudah dibelanjakan.",
    );
  }
  if (message == english.message209) return tr("Kalau beli Rp");
  if (message == english.message210) {
    return tr("Kalau beli barang Rp300 ribu, uangku masih cukup?");
  }
  if (message == english.message211) return tr("Kata Sandi");
  if (message == english.message212) return tr("Kata Sandi Baru");
  if (message == english.message213) return tr("Kata Sandi Diperbarui");
  if (message == english.message214) return tr("Kata sandi");
  if (message == english.message215) return tr("Kata sandi baru");
  if (message == english.message216) return tr("Kata sandi belum sama.");
  if (message == english.message217) {
    return tr("Kata sandi diperbarui. Masuk dengan kata sandi baru.");
  }
  if (message == english.message218) {
    return tr("Kata sandi maksimal 128 karakter.");
  }
  if (message == english.message219) {
    return tr("Kata sandi minimal 15 karakter.");
  }
  if (message == english.message220) {
    return tr("Kata sandi tidak boleh mengandung spasi.");
  }
  if (message == english.message221) return tr("Kata sandi wajib diisi.");
  if (message == english.message222) return tr("Kategori");
  if (message == english.message223) {
    return tr("Kategori belum dapat dimuat. Coba lagi.");
  }
  if (message == english.message224) return tr("Kategori dipilih");
  if (message == english.message225) return tr("Kebutuhan Harian");
  if (message == english.message226) return tr("Keluar");
  if (message == english.message227) return tr("Keluar dari pengaturan?");
  if (message == english.message228) return tr("Kembali");
  if (message == english.message229) return tr("Kembali ke Login");
  if (message == english.message230) return tr("Kesehatan");
  if (message == english.message231) return tr("Ketahanan Dana Tetap");
  if (message == english.message232) return tr("Keuangan");
  if (message == english.message233) return tr("Kewajiban");
  if (message == english.message234) return tr("Kewajiban & Dana Cadangan");
  if (message == english.message235) return tr("Kewajiban Rutin");
  if (message == english.message236) return tr("Kewajiban Terdekat");
  if (message == english.message237) return tr("Kewajiban belum dibayar");
  if (message == english.message238) return tr("Kewajiban utama");
  if (message == english.message239) {
    return tr("Kewajiban yang sudah dibayar tidak perlu dicadangkan lagi.");
  }
  if (message == english.message241) return tr("Kirim");
  if (message == english.message242) return tr("Kirim pesan");
  if (message == english.message243) return tr("Kirim token reset");
  if (message == english.message245) return tr("Kirim ulang tautan");
  if (message == english.message246) return tr("Kirim ulang token");
  if (message == english.message247) return tr("Kisaran Harga");
  if (message == english.message248) {
    return tr(
      "Kisaran harga dari penyedia bukan harga per porsi. Periksa harga langsung di tempat. Data menu dan jarak belum tersedia.",
    );
  }
  if (message == english.message249) return tr("Kondisi keuangan");
  if (message == english.message250) {
    return tr(
      "Koneksi atau layanan AI sedang bermasalah. Data keuanganmu tetap tersimpan.",
    );
  }
  if (message == english.message251) {
    return tr("Koneksi terlalu lama. Silakan coba lagi.");
  }
  if (message == english.message252) return tr("Konfirmasi Kata Sandi");
  if (message == english.message253) return tr("Konfirmasi kata sandi baru");
  if (message == english.message254) {
    return tr("Konfirmasi kata sandi berbeda.");
  }
  if (message == english.message255) {
    return tr("Konfirmasi kata sandi wajib diisi.");
  }
  if (message == english.message256) return tr("Kota Perantauan");
  if (message == english.message257) return tr("Kota perantauan wajib diisi.");
  if (message == english.message258) return tr("Kuliah");
  if (message == english.message259) return tr("Lagi Nyari Makanan Murah?");
  if (message == english.message260) return tr("Lainnya");
  if (message == english.message262) return tr("Lanjut");
  if (message == english.message263) return tr("Lanjut Mengisi");
  if (message == english.message264) return tr("Lanjutkan Mengisi");
  if (message == english.message265) return tr("Lanjutkan Pengaturan");
  if (message == english.message266) {
    return tr(
      "Layanan lokasi belum aktif. Aktifkan lokasi atau pilih area secara manual.",
    );
  }
  if (message == english.message267) return tr("Lebih Cepat Habis");
  if (message == english.message269) return tr("Lihat Safe-To-Spend");
  if (message == english.message270) return tr("Lihat Semuanya");
  if (message == english.message271) return tr("Lihat Simulasi");
  if (message == english.message272) {
    return tr("Lihat dana tersedia dan batas harian sebelum menyimpan.");
  }
  if (message == english.message273) return tr("Lihat demo");
  if (message == english.message274) return tr("Lihat detail →");
  if (message == english.message275) return tr("Lihat pratinjau");
  if (message == english.message276) return tr("Lihat rincian batas harianmu");
  if (message == english.message277) return tr("Lihat simulasi");
  if (message == english.message278) return tr("Logo Rantau+");
  if (message == english.message279) {
    return tr(
      "Lokasi belum berhasil diperoleh. Coba lagi atau pilih area secara manual.",
    );
  }
  if (message == english.message280) {
    return tr(
      "Lokasi digunakan untuk menemukan tempat makan terdekat. Kamu bisa memilih area secara manual.",
    );
  }
  if (message == english.message281) return tr("Lunas");
  if (message == english.message282) return tr("Lunas · ");
  if (message == english.message283) return tr("Lupa Kata Sandi?");
  if (message == english.message284) return tr("Lupa kata sandi");
  if (message == english.message285) return tr("Lupa kata sandi?");
  if (message == english.message286) return tr("Maksimal 200 karakter.");
  if (message == english.message287) return tr("Maksimal 50 kewajiban");
  if (message == english.message288) return tr("Masuk");
  if (message == english.message289) return tr("Masuk atau daftar");
  if (message == english.message290) return tr("Masuk dengan akun lain");
  if (message == english.message291) {
    return tr("Masuk kembali untuk melanjutkan.");
  }
  if (message == english.message292) {
    return tr("Masuk untuk bertanya tentang kondisi keuanganmu.");
  }
  if (message == english.message293) {
    return tr("Masuk untuk melanjutkan rencana keuanganmu.");
  }
  if (message == english.message294) return tr("Masuk untuk melihat profilmu");
  if (message == english.message295) return tr("Masuk untuk melihat rencanamu");
  if (message == english.message296) {
    return tr("Masuk untuk melihat transaksimu");
  }
  if (message == english.message297) {
    return tr("Masukkan alamat email yang valid.");
  }
  if (message == english.message298) return tr("Masukkan anggaran");
  if (message == english.message299) {
    return tr("Masukkan anggaran lebih dari 0.");
  }
  if (message == english.message300) {
    return tr(
      "Masukkan email akunmu. Kami akan mengirim instruksi untuk mengatur ulang kata sandi.",
    );
  }
  if (message == english.message301) {
    return tr("Masukkan email akunmu. Kami akan mengirim token reset.");
  }
  if (message == english.message302) return tr("Masukkan email yang valid.");
  if (message == english.message303) {
    return tr(
      "Masukkan jumlah sisa uang aktualmu saat ini, bukan total uang masuk bulan ini.",
    );
  }
  if (message == english.message304) return tr("Masukkan kata sandi");
  if (message == english.message305) return tr("Masukkan kata sandi.");
  if (message == english.message306) {
    return tr("Masukkan nama kota yang valid, maksimal 100 karakter.");
  }
  if (message == english.message307) return tr("Masukkan nominal");
  if (message == english.message308) {
    return tr("Masukkan nominal lebih dari 0.");
  }
  if (message == english.message309) {
    return tr("Masukkan nominal lebih dari Rp0.");
  }
  if (message == english.message310) {
    return tr("Masukkan nominal rupiah yang valid.");
  }
  if (message == english.message311) {
    return tr("Masukkan nomor WhatsApp yang valid (8–15 digit).");
  }
  if (message == english.message312) {
    return tr("Masukkan tautan atau token pemulihan yang valid.");
  }
  if (message == english.message313) {
    return tr("Masukkan tautan atau token verifikasi yang valid.");
  }
  if (message == english.message314) return tr("Masukkan token reset.");
  if (message == english.message315) {
    return tr("Mau cek batas harian atau coba simulasi belanja?");
  }
  if (message == english.message316) return tr("Memeriksa pengaturan keuangan");
  if (message == english.message317) return tr("Memeriksa pengaturan…");
  if (message == english.message318) return tr("Memproses");
  if (message == english.message319) return tr("Memproses…");
  if (message == english.message320) return tr("Memuat form");
  if (message == english.message321) return tr("Memuat jawaban");
  if (message == english.message322) return tr("Memuat keuangan");
  if (message == english.message323) return tr("Memuat sesi");
  if (message == english.message324) return tr("Memuat transaksi");
  if (message == english.message325) return tr("Memuat…");
  if (message == english.message326) return tr("Memulihkan sesi…");
  if (message == english.message327) return tr("Mendatang");
  if (message == english.message328) {
    return tr("Mengambil informasi keuangan yang diperlukan.");
  }
  if (message == english.message329) return tr("Mengambil lokasi…");
  if (message == english.message330) return tr("Mengikuti tanggal pemasukan");
  if (message == english.message331) {
    return tr("Mengikuti tanggal pemasukan pada periode aktif.");
  }
  if (message == english.message332) return tr("Menunggu jawaban AI");
  if (message == english.message333) return tr("Minimal 15 karakter");
  if (message == english.message334) return tr("Minimal 8 karakter");
  if (message == english.message335) return tr("Muat transaksi berikutnya");
  if (message == english.message336) return tr("Muat ulang ringkasan");
  if (message == english.message337) return tr("Mulai");
  if (message == english.message338) {
    return tr(
      "Mulai dari sisa uang yang benar-benar kamu miliki. Kami bantu mengatur agar cukup selama periode yang dipilih.",
    );
  }
  if (message == english.message339) {
    return tr("Mulai perjalanan keuanganmu dengan akun baru.");
  }
  if (message == english.message341) return tr("Nama Kewajiban");
  if (message == english.message342) return tr("Nama Lengkap");
  if (message == english.message343) {
    return tr("Nama akun belum dimuat · Coba lagi");
  }
  if (message == english.message344) return tr("Nama kewajiban");
  if (message == english.message345) return tr("Nama kewajiban wajib diisi.");
  if (message == english.message346) return tr("Nama lengkap wajib diisi.");
  if (message == english.message347) return tr("Nama lengkapmu");
  if (message == english.message348) return tr("Nama maksimal 100 karakter.");
  if (message == english.message349) {
    return tr("Nama mengandung karakter yang tidak valid.");
  }
  if (message == english.message350) return tr("Nasi, warung, ayam geprek…");
  if (message == english.message351) return tr("Nominal");
  if (message == english.message352) return tr("Nominal Kewajiban");
  if (message == english.message353) {
    return tr("Nominal dan kategori akan diperhitungkan otomatis.");
  }
  if (message == english.message354) {
    return tr("Nominal harus berupa rupiah bulat lebih dari 0.");
  }
  if (message == english.message355) return tr("Nominal harus lebih dari Rp0.");
  if (message == english.message356) return tr("Nominal kewajiban");
  if (message == english.message357) return tr("Nominal simulasi");
  if (message == english.message358) {
    return tr("Nominal wajib diisi, termasuk jika Rp0.");
  }
  if (message == english.message359) return tr("Nomor WhatsApp (opsional)");
  if (message == english.message360) return tr("Notifikasi");
  if (message == english.message362) {
    return tr("Pastikan informasi akun tetap akurat.");
  }
  if (message == english.message363) return tr("Pemasukan");
  if (message == english.message367) {
    return tr("Pencarian maksimal 120 karakter.");
  }
  if (message == english.message368) {
    return tr(
      "Pencarian menggunakan AI Rantau dan kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.",
    );
  }
  if (message == english.message369) {
    return tr("Pencarian tempat makan belum tersedia.");
  }
  if (message == english.message370) return tr("Pengaturan");
  if (message == english.message371) return tr("Pengeluaran");
  if (message == english.message372) return tr("Pengeluaran per Hari");
  if (message == english.message373) {
    return tr("Pengeluaran wajib yang belum lunas.");
  }
  if (message == english.message374) return tr("Pengingat");
  if (message == english.message375) {
    return tr("Pengingat belum tersedia untuk disimpan saat ini.");
  }
  if (message == english.message376) return tr("Pengingat harian");
  if (message == english.message378) return tr("Pengulangan");
  if (message == english.message379) {
    return tr("Penyimpanan preferensi belum tersedia dari server.");
  }
  if (message == english.message380) {
    return tr("Penyimpanan profil dan preferensi belum tersedia.");
  }
  if (message == english.message381) {
    return tr("Penyimpanan sesi belum dapat diakses. Silakan coba lagi.");
  }
  if (message == english.message382) {
    return tr("Penyimpanan sesi gagal diakses. Coba lagi.");
  }
  if (message == english.message383) {
    return tr("Perbarui nama dan data pribadi.");
  }
  if (message == english.message384) {
    return tr(
      "Perhatikan pola belanjamu agar dana cukup sampai pemasukan berikutnya.",
    );
  }
  if (message == english.message385) return tr("Periksa Alokasi Dana");
  if (message == english.message386) return tr("Periksa Emailmu");
  if (message == english.message387) return tr("Periksa Safe-to-Spend");
  if (message == english.message388) {
    return tr("Periksa angka sebelum mulai menggunakan RANTAU+.");
  }
  if (message == english.message389) return tr("Periksa emailmu");
  if (message == english.message390) {
    return tr(
      "Periksa folder spam jika email belum terlihat. Jika sudah memiliki akun, pilih Masuk di bawah.",
    );
  }
  if (message == english.message391) {
    return tr("Periksa kolom yang ditandai, lalu coba lagi.");
  }
  if (message == english.message392) return tr("Periode Perencanaan");
  if (message == english.message393) {
    return tr("Perkiraan aman untuk hari ini.");
  }
  if (message == english.message394) {
    return tr("Permintaan belum berhasil. Silakan coba lagi.");
  }
  if (message == english.message395) return tr("Permintaan gagal. Coba lagi.");
  if (message == english.message397) {
    return tr("Permintaan tautan verifikasi telah dikirim.");
  }
  if (message == english.message398) {
    return tr("Persetujuan diperlukan untuk melanjutkan.");
  }
  if (message == english.message399) {
    return tr("Pertanyaan maksimal 1000 karakter.");
  }
  if (message == english.message400) {
    return tr(
      "Perubahan profil belum tersedia dari server. Data akun tetap bisa dilihat.",
    );
  }
  if (message == english.message401) {
    return tr("Perubahan transaksi belum disimpan.");
  }
  if (message == english.message402) {
    return tr("Perubahan yang belum disimpan akan hilang.");
  }
  if (message == english.message403) return tr("Pilih");
  if (message == english.message404) return tr("Pilih area secara manual");
  if (message == english.message405) return tr("Pilih jatuh tempo");
  if (message == english.message406) return tr("Pilih kategori");
  if (message == english.message407) return tr("Pilih kategori pengingat.");
  if (message == english.message408) {
    return tr("Pilih kategori terlebih dahulu.");
  }
  if (message == english.message409) {
    return tr("Pilih pengingat yang kamu butuhkan.");
  }
  if (message == english.message410) return tr("Pilih sumber pemasukan");
  if (message == english.message411) return tr("Pilih tanggal");
  if (message == english.message412) {
    return tr("Pilih tanggal dan waktu yang belum lewat.");
  }
  if (message == english.message413) return tr("Pilih tanggal jatuh tempo");
  if (message == english.message414) return tr("Pilih tanggal jatuh tempo.");
  if (message == english.message415) {
    return tr("Pilih tanggal pada atau sebelum pemasukan.");
  }
  if (message == english.message416) return tr("Pilih tanggal pemasukan");
  if (message == english.message417) return tr("Pilih tanggal pemasukan.");
  if (message == english.message418) {
    return tr("Pilihan makan berdasarkan anggaran dan lokasi.");
  }
  if (message == english.message419) {
    return tr(
      "Pola belanja saat ini berpotensi membuat dana habis sebelum target.",
    );
  }
  if (message == english.message420) {
    return tr(
      "Pola belanja saat ini diperkirakan cukup sampai pemasukan berikutnya.",
    );
  }
  if (message == english.message421) {
    return tr("Pola belanjamu diperkirakan membuat dana cepat habis.");
  }
  if (message == english.message422) return tr("Pratinjau");
  if (message == english.message423) {
    return tr("Preferensi belum menjadwalkan notifikasi perangkat.");
  }
  if (message == english.message424) {
    return tr(
      "Preferensi tersimpan pada preview ini. Notifikasi belum dijadwalkan.",
    );
  }
  if (message == english.message425) return tr("Privasi dan keamanan");
  if (message == english.message426) return tr("Profil");
  if (message == english.message427) return tr("Profil Saya");
  if (message == english.message428) {
    return tr("Profil dan preferensi bersifat pribadi.");
  }
  if (message == english.message429) return tr("Proyeksi saldo");
  if (message == english.message430) return tr("Proyeksi saldo akhir");
  if (message == english.message431) {
    return tr("Proyeksi saldo setelah belanja");
  }
  if (message == english.message432) {
    return tr(
      "Radius pencarian saat ini ditetapkan layanan: 2 km. Jarak tiap tempat belum tersedia.",
    );
  }
  if (message == english.message433) return tr("Rata-rata pengeluaran harian");
  if (message == english.message434) return tr("Rekomendasi Makan");
  if (message == english.message435) return tr("Rencana");
  if (message == english.message436) return tr("Rencana & Pengingat");
  if (message == english.message437) return tr("Rencana belanja per hari");
  if (message == english.message438) return tr("Rencanakan kebutuhan");
  if (message == english.message439) {
    return tr(
      "Rencanakan uang, ingat kewajiban, dan jalani hari dengan lebih tenang.",
    );
  }
  if (message == english.message440) {
    return tr("Respons sesi tidak valid. Coba lagi.");
  }
  if (message == english.message441) {
    return tr("Respons simulasi tidak lengkap. Coba lagi.");
  }
  if (message == english.message442) return tr("Rincian Hari Ini");
  if (message == english.message443) {
    return tr("Rincian aktivitas yang telah dicatat.");
  }
  if (message == english.message444) {
    return tr("Rincian harian belum tersedia dari server.");
  }
  if (message == english.message445) return tr("Rincian keuangan");
  if (message == english.message446) return tr("Rincian periode");
  if (message == english.message447) return tr("Ringkasan Keuanganmu");
  if (message == english.message448) return tr("Ringkasan demo gagal dimuat.");
  if (message == english.message449) {
    return tr("Ringkasan gagal dimuat. Periksa koneksi ke backend.");
  }
  if (message == english.message450) return tr("Ringkasan keuangan");
  if (message == english.message451) return tr("Riwayat Transaksi");
  if (message == english.message452) {
    return tr("Riwayat transaksi bersifat pribadi.");
  }
  if (message == english.message453) return tr("Runway Saat Ini");
  if (message == english.message454) return tr("Runway Simulasi");
  if (message == english.message457) return tr("Saldo Aktual");
  if (message == english.message458) return tr("Saldo Awal");
  if (message == english.message459) return tr("Saldo awal");
  if (message == english.message460) return tr("Saldo dan pemasukan");
  if (message == english.message461) return tr("Satu Saldo Gabungan");
  if (message == english.message462) return tr("Saya Punya Tautan Pemulihan");
  if (message == english.message463) {
    return tr("Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.");
  }
  if (message == english.message464) return tr("Sebelumnya");
  if (message == english.message465) return tr("Sedang buka");
  if (message == english.message466) return tr("Sedang menyiapkan jawaban...");
  if (message == english.message467) return tr("Sedang tutup");
  if (message == english.message468) return tr("Segera hadir");
  if (message == english.message469) return tr("Sekali Bayar");
  if (message == english.message470) return tr("Selamat Datang Kembali");
  if (message == english.message471) return tr("Selamat datang kembali");
  if (message == english.message472) return tr("Selesai");
  if (message == english.message473) return tr("Selesaikan");
  if (message == english.message474) return tr("Selisih");
  if (message == english.message475) return tr("Sembunyikan kata sandi");
  if (message == english.message476) return tr("Semua");
  if (message == english.message477) return tr("Semua kategori");
  if (message == english.message478) {
    return tr("Sertakan minimal 1 huruf kapital (A–Z).");
  }
  if (message == english.message479) {
    return tr("Sertakan minimal 1 simbol, misalnya !, @, #, atau %.");
  }
  if (message == english.message480) {
    return tr("Sesi belum dapat disimpan dengan aman. Coba lagi.");
  }
  if (message == english.message481) {
    return tr("Sesi berakhir. Masuk kembali untuk melanjutkan.");
  }
  if (message == english.message482) {
    return tr(
      "Sesi lokal sudah dihapus. Pencabutan sesi server belum dapat dikonfirmasi.",
    );
  }
  if (message == english.message483) return tr("Sesuaikan Dengan Kondisimu");
  if (message == english.message484) {
    return tr("Sesuaikan pencarian dengan sisa uangmu.");
  }
  if (message == english.message485) {
    return tr("Sesuaikan pengalaman aplikasi.");
  }
  if (message == english.message486) return tr("Setiap Bulan");
  if (message == english.message487) return tr("Setiap Minggu");
  if (message == english.message488) return tr("Setiap bulan");
  if (message == english.message489) return tr("Setiap minggu");
  if (message == english.message490) return tr("Siapkan Keuanganmu");
  if (message == english.message491) return tr("Siapkan keuanganmu dulu");
  if (message == english.message492) return tr("Silakan coba lagi.");
  if (message == english.message493) return tr("Simpan");
  if (message == english.message494) return tr("Simpan & Mulai");
  if (message == english.message495) return tr("Simpan Kata Sandi");
  if (message == english.message496) return tr("Simpan Kewajiban");
  if (message == english.message497) return tr("Simpan Perubahan");
  if (message == english.message498) return tr("Simpan Preferensi");
  if (message == english.message499) return tr("Simpan kata sandi baru");
  if (message == english.message500) return tr("Simpan pengaturan");
  if (message == english.message501) return tr("Simulasi");
  if (message == english.message502) return tr("Simulasi Hemat");
  if (message == english.message503) {
    return tr("Simulasi tidak menyimpan transaksi.");
  }
  if (message == english.message504) return tr("Sisa Aman Hari Ini");
  if (message == english.message505) return tr("Sisa dana gabungan");
  if (message == english.message507) return tr("Sisa harian");
  if (message == english.message508) return tr("Sisa waktu hingga pemasukan");
  if (message == english.message509) {
    return tr("Sisihkan kebutuhan yang wajib dibayar terlebih dahulu.");
  }
  if (message == english.message510) return tr("Status keuangan");
  if (message == english.message512) return tr("Sudah membayar tagihan?");
  if (message == english.message513) return tr("Sudah punya akun?");
  if (message == english.message514) return tr("Sudah punya akun? Masuk");
  if (message == english.message515) return tr("Sudah terverifikasi? Masuk");
  if (message == english.message516) return tr("Sumber Pemasukan");
  if (message == english.message517) return tr("Sumber: Google Maps");
  if (message == english.message519) return tr("Tagihan Aktif");
  if (message == english.message520) return tr("Tagihan dan dana cadangan");
  if (message == english.message521) {
    return tr("Tagihan dan pengingat bersifat pribadi.");
  }
  if (message == english.message522) return tr("Tagihan mendekati jatuh tempo");
  if (message == english.message525) return tr("Tambah Kewajiban");
  if (message == english.message526) return tr("Tambah Pengingat");
  if (message == english.message527) return tr("Tambah Tagihan");
  if (message == english.message528) return tr("Tambah kewajiban");
  if (message == english.message529) {
    return tr(
      "Tambah riwayat pengeluaran agar sistem bisa mengestimasi rata-rata belanjamu.",
    );
  }
  if (message == english.message530) return tr("Tampilan");
  if (message == english.message531) return tr("Tampilkan kata sandi");
  if (message == english.message532) return tr("Tandai Lunas");
  if (message == english.message533) return tr("Tandai Selesai");
  if (message == english.message534) return tr("Tanggal");
  if (message == english.message535) {
    return tr("Tanggal akun belum dapat dimuat.");
  }
  if (message == english.message536) {
    return tr("Tanggal harus setelah hari ini.");
  }
  if (message == english.message537) return tr("Tanggal pemasukan berikutnya");
  if (message == english.message538) {
    return tr("Tanggal pemasukan berikutnya (opsional)");
  }
  if (message == english.message539) return tr("Tanggal pengingat");
  if (message == english.message540) {
    return tr("Tanggal tidak boleh di masa depan.");
  }
  if (message == english.message541) return tr("Tanggal transaksi");
  if (message == english.message542) return tr("Tanya AI");
  if (message == english.message543) {
    return tr("Tanya AI Rantau tentang kondisi uangmu.");
  }
  if (message == english.message544) {
    return tr(
      "Tanya kondisi uangmu atau cari cara mengatur pengeluaran dengan lebih tenang.",
    );
  }
  if (message == english.message545) return tr("Tanyakan sesuatu...");
  if (message == english.message546) {
    return tr("Tanyakan tentang uang dan kebutuhanmu.");
  }
  if (message == english.message547) return tr("Tautan atau token pemulihan");
  if (message == english.message548) return tr("Tautan atau token verifikasi");
  if (message == english.message549) {
    return tr("Tautan belum dapat dibuka. Coba lagi.");
  }
  if (message == english.message550) return tr("Tautan tempat belum tersedia.");
  if (message == english.message552) {
    return tr("Teman Perjalanan\nFinansialmu.");
  }
  if (message == english.message553) return tr("Tempel tautan dari email");
  if (message == english.message554) {
    return tr("Tempel tautan dari email, lalu buat kata sandi baru.");
  }
  if (message == english.message555) return tr("Tepat waktu");
  if (message == english.message556) return tr("Terang (Light Mode)");
  if (message == english.message558) {
    return tr(
      "Termasuk transaksi pelunasan tagihan; berbeda dari perhitungan belanja harian.",
    );
  }
  if (message == english.message559) return tr("Terpakai hari ini");
  if (message == english.message560) return tr("Tidak ada catatan");
  if (message == english.message561) {
    return tr("Tidak ada tagihan pada filter ini");
  }
  if (message == english.message562) {
    return tr("Tidak dapat terhubung. Periksa koneksi lalu coba lagi.");
  }
  if (message == english.message563) return tr("Tinggalkan");
  if (message == english.message564) return tr("Tinggalkan isian?");
  if (message == english.message565) return tr("Tulis pertanyaan");
  if (message == english.message566) {
    return tr("Tulis pertanyaan terlebih dahulu.");
  }
  if (message == english.message567) return tr("Tutup");
  if (message == english.message568) return tr("Tutup chat");
  if (message == english.message569) return tr("Transaksi");
  if (message == english.message570) return tr("Transaksi Tersimpan");
  if (message == english.message571) {
    return tr("Transaksi pelunasan tagihan hanya dapat diubah catatannya.");
  }
  if (message == english.message572) return tr("Transaksi tidak ditemukan");
  if (message == english.message574) {
    return tr(
      "Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.",
    );
  }
  if (message == english.message575) return tr("Ubah Alokasi");
  if (message == english.message576) return tr("Ubah Kewajiban");
  if (message == english.message577) return tr("Ubah foto profil");
  if (message == english.message578) return tr("Ulangi kata sandi");
  if (message == english.message579) {
    return tr("Unggah foto belum tersedia dari server.");
  }
  if (message == english.message580) return tr("Verifikasi & Masuk");
  if (message == english.message581) return tr("Waktu");
  if (message == english.message582) {
    return tr("Waktu pengingat sudah lewat. Pilih jeda yang lebih singkat.");
  }
  if (message == english.message583) return tr("Waspada");
  if (message == english.message584) return tr("Ya, Buang");
  if (message == english.message585) return tr("Ya, Hapus");
  if (message == english.message586) return tr("Ya, Keluar");
  if (message == english.message587) return tr("Ya, Sudah Lunas");
  if (message == english.message588) return tr("Yakin Untuk Keluar Dari Akun?");
  if (message == english.message589) {
    return tr("Yuk, lihat kondisi keuanganmu hari ini.");
  }
  if (message == english.message590) return tr("Token baru dikirim.");
  if (message == english.message591) return tr("Token reset");
  if (message == english.message592) return tr("hari");
  if (message == english.message593) return tr("bulan");
  if (message == english.message603) return tr("Tips AI Companion");
  if (message == english.message609) return tr("Bahasa mengikuti perangkat");
  if (message == english.message610) {
    return tr("Bahasa tersimpan di perangkat ini.");
  }
  if (message == english.message611) {
    return tr("Bahasa berubah, tetapi belum dapat disimpan. Coba lagi.");
  }
  if (message == english.message612) return tr("Mengikuti perangkat");
  if (message == english.message613) {
    return tr("Email atau kata sandi tidak sesuai.");
  }
  if (message == english.message614) {
    return tr("Terlalu banyak permintaan. Coba lagi nanti.");
  }
  if (message == english.message615) {
    return tr("Tautan atau token sudah tidak valid.");
  }
  if (message == english.message616) {
    return tr("Layanan AI sedang tidak tersedia.");
  }
  return message;
}
