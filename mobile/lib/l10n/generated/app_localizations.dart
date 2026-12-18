import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// Indonesian UI source: 1 hari sebelumnya
  ///
  /// In id, this message translates to:
  /// **'1 hari sebelumnya'**
  String get message000;

  /// Indonesian UI source: 1 jam sebelumnya
  ///
  /// In id, this message translates to:
  /// **'1 jam sebelumnya'**
  String get message001;

  /// Indonesian UI source: 15 menit sebelumnya
  ///
  /// In id, this message translates to:
  /// **'15 menit sebelumnya'**
  String get message002;

  /// Indonesian UI source: 7 hari terakhir · pengeluaran tercatat
  ///
  /// In id, this message translates to:
  /// **'7 hari terakhir · pengeluaran tercatat'**
  String get message003;

  /// Indonesian UI source: 15–128 karakter, minimal 1 huruf kapital (A–Z) dan 1 simbol, tanpa spasi.
  ///
  /// In id, this message translates to:
  /// **'15–128 karakter, minimal 1 huruf kapital (A–Z) dan 1 simbol, tanpa spasi.'**
  String get message004;

  /// Indonesian UI source: Access token disimpan di memori. Jika memilih Ingat saya, refresh token disimpan melalui penyimpanan aman perangkat. /  / Chat personal memerlukan sesi akun. Jangan membagikan kata sandi atau kode verifikasi di chat. /  / Pengelolaan izin, kebijakan privasi, dan penghapusan akun belum tersedia pada tahap ini.
  ///
  /// In id, this message translates to:
  /// **'Access token disimpan di memori. Jika memilih Ingat saya, refresh token disimpan melalui penyimpanan aman perangkat.\n\nChat personal memerlukan sesi akun. Jangan membagikan kata sandi atau kode verifikasi di chat.\n\nPengelolaan izin, kebijakan privasi, dan penghapusan akun belum tersedia pada tahap ini.'**
  String get message005;

  /// Indonesian UI source: Ada kewajiban yang jatuh temponya melewati akhir periode. Ketuk kewajiban tersebut untuk memperbaikinya.
  ///
  /// In id, this message translates to:
  /// **'Ada kewajiban yang jatuh temponya melewati akhir periode. Ketuk kewajiban tersebut untuk memperbaikinya.'**
  String get message006;

  /// Indonesian UI source: Ada yang bisa kubantu?
  ///
  /// In id, this message translates to:
  /// **'Ada yang bisa kubantu?'**
  String get message007;

  /// Indonesian UI source: Akhir periode
  ///
  /// In id, this message translates to:
  /// **'Akhir periode'**
  String get message008;

  /// Indonesian UI source: Akun dan preferensi RANTAU+.
  ///
  /// In id, this message translates to:
  /// **'Akun dan preferensi RANTAU+.'**
  String get message009;

  /// Indonesian UI source: Akunmu aktif. Lanjutkan masuk untuk menyiapkan keuangan.
  ///
  /// In id, this message translates to:
  /// **'Akunmu aktif. Lanjutkan masuk untuk menyiapkan keuangan.'**
  String get message010;

  /// Indonesian UI source: Alamat belum tersedia
  ///
  /// In id, this message translates to:
  /// **'Alamat belum tersedia'**
  String get message011;

  /// Indonesian UI source: Alokasi Melebihi Saldo
  ///
  /// In id, this message translates to:
  /// **'Alokasi Melebihi Saldo'**
  String get message012;

  /// Indonesian UI source: Aman
  ///
  /// In id, this message translates to:
  /// **'Aman'**
  String get message013;

  /// Indonesian UI source: Anggaran maksimal
  ///
  /// In id, this message translates to:
  /// **'Anggaran maksimal'**
  String get message014;

  /// Indonesian UI source: Angka dihitung oleh sistem. Pelunasan tagihan tidak dihitung dua kali dalam belanja harian.
  ///
  /// In id, this message translates to:
  /// **'Angka dihitung oleh sistem. Pelunasan tagihan tidak dihitung dua kali dalam belanja harian.'**
  String get message015;

  /// Indonesian UI source: Apa itu Financial Runway?
  ///
  /// In id, this message translates to:
  /// **'Apa itu Financial Runway?'**
  String get message016;

  /// Indonesian UI source: Area pencarian
  ///
  /// In id, this message translates to:
  /// **'Area pencarian'**
  String get message017;

  /// Indonesian UI source: Atur Keuangan
  ///
  /// In id, this message translates to:
  /// **'Atur Keuangan'**
  String get message018;

  /// Indonesian UI source: Atur Periode Keuangan
  ///
  /// In id, this message translates to:
  /// **'Atur Periode Keuangan'**
  String get message019;

  /// Indonesian UI source: Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi.
  ///
  /// In id, this message translates to:
  /// **'Atur keuangan periode ini terlebih dahulu sebelum mencatat transaksi.'**
  String get message020;

  /// Indonesian UI source: Atur periode
  ///
  /// In id, this message translates to:
  /// **'Atur periode'**
  String get message021;

  /// Indonesian UI source: Atur periode keuangan terlebih dahulu.
  ///
  /// In id, this message translates to:
  /// **'Atur periode keuangan terlebih dahulu.'**
  String get message022;

  /// Indonesian UI source: Atur saldo aktual dan periode untuk melihat ringkasan keuangan.
  ///
  /// In id, this message translates to:
  /// **'Atur saldo aktual dan periode untuk melihat ringkasan keuangan.'**
  String get message023;

  /// Indonesian UI source: Atur ulang periode
  ///
  /// In id, this message translates to:
  /// **'Atur ulang periode'**
  String get message024;

  /// Indonesian UI source: Bahasa
  ///
  /// In id, this message translates to:
  /// **'Bahasa'**
  String get message025;

  /// Indonesian UI source: Bahasa Indonesia
  ///
  /// In id, this message translates to:
  /// **'Bahasa Indonesia'**
  String get message026;

  /// Indonesian UI source: Batal
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get message027;

  /// Indonesian UI source: Batas Harian
  ///
  /// In id, this message translates to:
  /// **'Batas Harian'**
  String get message028;

  /// Indonesian UI source: Batas hari ini: {p0}
  ///
  /// In id, this message translates to:
  /// **'Batas hari ini: {p0}'**
  String message029(String p0);

  /// Indonesian UI source: Batas harian
  ///
  /// In id, this message translates to:
  /// **'Batas harian'**
  String get message030;

  /// Indonesian UI source: Batas harian baru
  ///
  /// In id, this message translates to:
  /// **'Batas harian baru'**
  String get message031;

  /// Indonesian UI source: Belum
  ///
  /// In id, this message translates to:
  /// **'Belum'**
  String get message032;

  /// Indonesian UI source: Belum Dapat Melanjutkan
  ///
  /// In id, this message translates to:
  /// **'Belum Dapat Melanjutkan'**
  String get message033;

  /// Indonesian UI source: Belum Lunas
  ///
  /// In id, this message translates to:
  /// **'Belum Lunas'**
  String get message034;

  /// Indonesian UI source: Belum ada data pengeluaran.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data pengeluaran.'**
  String get message035;

  /// Indonesian UI source: Belum ada kategori untuk jenis transaksi ini.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kategori untuk jenis transaksi ini.'**
  String get message036;

  /// Indonesian UI source: Belum ada kewajiban yang belum lunas.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kewajiban yang belum lunas.'**
  String get message037;

  /// Indonesian UI source: Belum ada kewajiban. Tambahkan tagihan yang belum dibayar, atau lanjutkan jika memang tidak ada.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kewajiban. Tambahkan tagihan yang belum dibayar, atau lanjutkan jika memang tidak ada.'**
  String get message038;

  /// Indonesian UI source: Belum ada kewajiban. Tambahkan tagihan yang perlu disisihkan.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kewajiban. Tambahkan tagihan yang perlu disisihkan.'**
  String get message039;

  /// Indonesian UI source: Belum ada pengeluaran hari ini.
  ///
  /// In id, this message translates to:
  /// **'Belum ada pengeluaran hari ini.'**
  String get message040;

  /// Indonesian UI source: Belum ada pengingat selesai
  ///
  /// In id, this message translates to:
  /// **'Belum ada pengingat selesai'**
  String get message041;

  /// Indonesian UI source: Belum ada pengingat, nih!
  ///
  /// In id, this message translates to:
  /// **'Belum ada pengingat, nih!'**
  String get message042;

  /// Indonesian UI source: Belum ada rekomendasi
  ///
  /// In id, this message translates to:
  /// **'Belum ada rekomendasi'**
  String get message043;

  /// Indonesian UI source: Belum ada tagihan, nih!
  ///
  /// In id, this message translates to:
  /// **'Belum ada tagihan, nih!'**
  String get message044;

  /// Indonesian UI source: Belum ada transaksi, nih!
  ///
  /// In id, this message translates to:
  /// **'Belum ada transaksi, nih!'**
  String get message045;

  /// Indonesian UI source: Belum berhasil masuk. Silakan coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Belum berhasil masuk. Silakan coba lagi.'**
  String get message046;

  /// Indonesian UI source: Belum bisa terhubung
  ///
  /// In id, this message translates to:
  /// **'Belum bisa terhubung'**
  String get message047;

  /// Indonesian UI source: Belum cukup data
  ///
  /// In id, this message translates to:
  /// **'Belum cukup data'**
  String get message048;

  /// Indonesian UI source: Belum cukup riwayat pengeluaran.
  ///
  /// In id, this message translates to:
  /// **'Belum cukup riwayat pengeluaran.'**
  String get message049;

  /// Indonesian UI source: Belum cukup sampai pemasukan berikutnya.
  ///
  /// In id, this message translates to:
  /// **'Belum cukup sampai pemasukan berikutnya.'**
  String get message050;

  /// Indonesian UI source: Belum lunas
  ///
  /// In id, this message translates to:
  /// **'Belum lunas'**
  String get message051;

  /// Indonesian UI source: Belum punya akun?
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun?'**
  String get message052;

  /// Indonesian UI source: Belum punya akun? Daftar
  ///
  /// In id, this message translates to:
  /// **'Belum punya akun? Daftar'**
  String get message053;

  /// Indonesian UI source: Belum tersedia
  ///
  /// In id, this message translates to:
  /// **'Belum tersedia'**
  String get message054;

  /// Indonesian UI source: Beranda
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get message055;

  /// Indonesian UI source: Berapa Safe-to-Spend saya?
  ///
  /// In id, this message translates to:
  /// **'Berapa Safe-to-Spend saya?'**
  String get message056;

  /// Indonesian UI source: Berapa Saldo Awalmu?
  ///
  /// In id, this message translates to:
  /// **'Berapa Saldo Awalmu?'**
  String get message057;

  /// Indonesian UI source: Berapa batas belanjaku hari ini?
  ///
  /// In id, this message translates to:
  /// **'Berapa batas belanjaku hari ini?'**
  String get message058;

  /// Indonesian UI source: Berhasil dicatat!
  ///
  /// In id, this message translates to:
  /// **'Berhasil dicatat!'**
  String get message059;

  /// Indonesian UI source: Berhasil diperbarui!
  ///
  /// In id, this message translates to:
  /// **'Berhasil diperbarui!'**
  String get message060;

  /// Indonesian UI source: Berisiko
  ///
  /// In id, this message translates to:
  /// **'Berisiko'**
  String get message061;

  /// Indonesian UI source: Boleh gunakan lokasimu?
  ///
  /// In id, this message translates to:
  /// **'Boleh gunakan lokasimu?'**
  String get message062;

  /// Indonesian UI source: Buang perubahan?
  ///
  /// In id, this message translates to:
  /// **'Buang perubahan?'**
  String get message063;

  /// Indonesian UI source: Buat Akunmu!
  ///
  /// In id, this message translates to:
  /// **'Buat Akunmu!'**
  String get message064;

  /// Indonesian UI source: Buat kata sandi baru
  ///
  /// In id, this message translates to:
  /// **'Buat kata sandi baru'**
  String get message065;

  /// Indonesian UI source: Buat pengingat supaya tidak lupa.
  ///
  /// In id, this message translates to:
  /// **'Buat pengingat supaya tidak lupa.'**
  String get message066;

  /// Indonesian UI source: Buat pengingat untuk kehidupan rantau.
  ///
  /// In id, this message translates to:
  /// **'Buat pengingat untuk kehidupan rantau.'**
  String get message067;

  /// Indonesian UI source: Buka AI Companion
  ///
  /// In id, this message translates to:
  /// **'Buka AI Companion'**
  String get message068;

  /// Indonesian UI source: Buka Financial Setup
  ///
  /// In id, this message translates to:
  /// **'Buka Financial Setup'**
  String get message069;

  /// Indonesian UI source: Buka Pengaturan
  ///
  /// In id, this message translates to:
  /// **'Buka Pengaturan'**
  String get message070;

  /// Indonesian UI source: Buka Rute di Maps
  ///
  /// In id, this message translates to:
  /// **'Buka Rute di Maps'**
  String get message071;

  /// Indonesian UI source: Butuh teman diskusi?
  ///
  /// In id, this message translates to:
  /// **'Butuh teman diskusi?'**
  String get message072;

  /// Indonesian UI source: Cari
  ///
  /// In id, this message translates to:
  /// **'Cari'**
  String get message073;

  /// Indonesian UI source: Cari Resto
  ///
  /// In id, this message translates to:
  /// **'Cari Resto'**
  String get message074;

  /// Indonesian UI source: Cari makanan atau tempat
  ///
  /// In id, this message translates to:
  /// **'Cari makanan atau tempat'**
  String get message075;

  /// Indonesian UI source: Cari transaksi atau nominal…
  ///
  /// In id, this message translates to:
  /// **'Cari transaksi atau nominal…'**
  String get message076;

  /// Indonesian UI source: Cari, filter, dan pantau aktivitas uangmu.
  ///
  /// In id, this message translates to:
  /// **'Cari, filter, dan pantau aktivitas uangmu.'**
  String get message077;

  /// Indonesian UI source: Cash, bank, dan e-wallet digabung
  ///
  /// In id, this message translates to:
  /// **'Cash, bank, dan e-wallet digabung'**
  String get message078;

  /// Indonesian UI source: Catat
  ///
  /// In id, this message translates to:
  /// **'Catat'**
  String get message079;

  /// Indonesian UI source: Catat Transaksi
  ///
  /// In id, this message translates to:
  /// **'Catat Transaksi'**
  String get message080;

  /// Indonesian UI source: Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.
  ///
  /// In id, this message translates to:
  /// **'Catat pengeluaran pertamamu supaya laporan dan estimasi semakin akurat.'**
  String get message081;

  /// Indonesian UI source: Catat pengeluaran untuk memperoleh estimasi ketahanan dana.
  ///
  /// In id, this message translates to:
  /// **'Catat pengeluaran untuk memperoleh estimasi ketahanan dana.'**
  String get message082;

  /// Indonesian UI source: Catat saldo aktual
  ///
  /// In id, this message translates to:
  /// **'Catat saldo aktual'**
  String get message083;

  /// Indonesian UI source: Catat tagihan agar tidak kelewat.
  ///
  /// In id, this message translates to:
  /// **'Catat tagihan agar tidak kelewat.'**
  String get message084;

  /// Indonesian UI source: Catat tagihanmu supaya tidak lupa.
  ///
  /// In id, this message translates to:
  /// **'Catat tagihanmu supaya tidak lupa.'**
  String get message085;

  /// Indonesian UI source: Catatan
  ///
  /// In id, this message translates to:
  /// **'Catatan'**
  String get message086;

  /// Indonesian UI source: Catatan (opsional)
  ///
  /// In id, this message translates to:
  /// **'Catatan (opsional)'**
  String get message087;

  /// Indonesian UI source: Catatan keuanganmu telah diperbarui.
  ///
  /// In id, this message translates to:
  /// **'Catatan keuanganmu telah diperbarui.'**
  String get message088;

  /// Indonesian UI source: Catatan maksimal 200 karakter tanpa karakter kosong.
  ///
  /// In id, this message translates to:
  /// **'Catatan maksimal 200 karakter tanpa karakter kosong.'**
  String get message089;

  /// Indonesian UI source: Catatan maksimal 200 karakter.
  ///
  /// In id, this message translates to:
  /// **'Catatan maksimal 200 karakter.'**
  String get message090;

  /// Indonesian UI source: Cek jadwal dan selesaikan pembayaran.
  ///
  /// In id, this message translates to:
  /// **'Cek jadwal dan selesaikan pembayaran.'**
  String get message091;

  /// Indonesian UI source: Cek tempat makan sesuai anggaran di sekitarmu.
  ///
  /// In id, this message translates to:
  /// **'Cek tempat makan sesuai anggaran di sekitarmu.'**
  String get message092;

  /// Indonesian UI source: Coba Lagi
  ///
  /// In id, this message translates to:
  /// **'Coba Lagi'**
  String get message093;

  /// Indonesian UI source: Coba Tanyakan
  ///
  /// In id, this message translates to:
  /// **'Coba Tanyakan'**
  String get message094;

  /// Indonesian UI source: Coba area lain, ubah pencarian, atau sesuaikan anggaran.
  ///
  /// In id, this message translates to:
  /// **'Coba area lain, ubah pencarian, atau sesuaikan anggaran.'**
  String get message095;

  /// Indonesian UI source: Coba kata pencarian atau filter lainnya.
  ///
  /// In id, this message translates to:
  /// **'Coba kata pencarian atau filter lainnya.'**
  String get message096;

  /// Indonesian UI source: Coba lagi
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get message097;

  /// Indonesian UI source: Coba nominal lain
  ///
  /// In id, this message translates to:
  /// **'Coba nominal lain'**
  String get message098;

  /// Indonesian UI source: Coba simulasi belanja
  ///
  /// In id, this message translates to:
  /// **'Coba simulasi belanja'**
  String get message099;

  /// Indonesian UI source: Contoh: Bayar Uang Kos
  ///
  /// In id, this message translates to:
  /// **'Contoh: Bayar Uang Kos'**
  String get message100;

  /// Indonesian UI source: Contoh: Kampus B UNAIR, Surabaya
  ///
  /// In id, this message translates to:
  /// **'Contoh: Kampus B UNAIR, Surabaya'**
  String get message101;

  /// Indonesian UI source: Contoh: Pembayaran via transfer bank
  ///
  /// In id, this message translates to:
  /// **'Contoh: Pembayaran via transfer bank'**
  String get message102;

  /// Indonesian UI source: Contoh: Tagihan Kos
  ///
  /// In id, this message translates to:
  /// **'Contoh: Tagihan Kos'**
  String get message103;

  /// Indonesian UI source: Contoh: Uang kos
  ///
  /// In id, this message translates to:
  /// **'Contoh: Uang kos'**
  String get message104;

  /// Indonesian UI source: Contoh: makan siang di kantin
  ///
  /// In id, this message translates to:
  /// **'Contoh: makan siang di kantin'**
  String get message105;

  /// Indonesian UI source: Cukup {p0} hari · target {p1} hari
  ///
  /// In id, this message translates to:
  /// **'Cukup {count0, plural, other{{p0}}} hari · target {count1, plural, other{{p1}}} hari'**
  String message106(String p0, String p1, num count0, num count1);

  /// Indonesian UI source: Daftar
  ///
  /// In id, this message translates to:
  /// **'Daftar'**
  String get message107;

  /// Indonesian UI source: Daftar Tagihan
  ///
  /// In id, this message translates to:
  /// **'Daftar Tagihan'**
  String get message108;

  /// Indonesian UI source: Dana Cadangan
  ///
  /// In id, this message translates to:
  /// **'Dana Cadangan'**
  String get message109;

  /// Indonesian UI source: Dana Tersedia
  ///
  /// In id, this message translates to:
  /// **'Dana Tersedia'**
  String get message110;

  /// Indonesian UI source: Dana cadangan
  ///
  /// In id, this message translates to:
  /// **'Dana cadangan'**
  String get message111;

  /// Indonesian UI source: Dana diperkirakan cukup {p0} hari.
  ///
  /// In id, this message translates to:
  /// **'Dana diperkirakan cukup {count0, plural, other{{p0}}} hari.'**
  String message112(String p0, num count0);

  /// Indonesian UI source: Dana diperkirakan mencukupi hingga akhir periode.
  ///
  /// In id, this message translates to:
  /// **'Dana diperkirakan mencukupi hingga akhir periode.'**
  String get message113;

  /// Indonesian UI source: Dana tersedia
  ///
  /// In id, this message translates to:
  /// **'Dana tersedia'**
  String get message114;

  /// Indonesian UI source: Dana tersedia masih negatif.
  ///
  /// In id, this message translates to:
  /// **'Dana tersedia masih negatif.'**
  String get message115;

  /// Indonesian UI source: Dana tersedia setelah belanja
  ///
  /// In id, this message translates to:
  /// **'Dana tersedia setelah belanja'**
  String get message116;

  /// Indonesian UI source: Dana tersedia {p0}. Kurangi kewajiban atau cadangan, atau periksa kembali saldo aktual.
  ///
  /// In id, this message translates to:
  /// **'Dana tersedia {p0}. Kurangi kewajiban atau cadangan, atau periksa kembali saldo aktual.'**
  String message117(String p0);

  /// Indonesian UI source: Dana yang disisihkan
  ///
  /// In id, this message translates to:
  /// **'Dana yang disisihkan'**
  String get message118;

  /// Indonesian UI source: Data dan sesi akan diperiksa kembali saat koneksi tersedia.
  ///
  /// In id, this message translates to:
  /// **'Data dan sesi akan diperiksa kembali saat koneksi tersedia.'**
  String get message119;

  /// Indonesian UI source: Data demo ·
  ///
  /// In id, this message translates to:
  /// **'Data demo · '**
  String get message120;

  /// Indonesian UI source: Detail Tagihan
  ///
  /// In id, this message translates to:
  /// **'Detail Tagihan'**
  String get message121;

  /// Indonesian UI source: Detail Tempat Makan
  ///
  /// In id, this message translates to:
  /// **'Detail Tempat Makan'**
  String get message122;

  /// Indonesian UI source: Detail Transaksi
  ///
  /// In id, this message translates to:
  /// **'Detail Transaksi'**
  String get message123;

  /// Indonesian UI source: Diperkirakan cukup sampai pemasukan berikutnya.
  ///
  /// In id, this message translates to:
  /// **'Diperkirakan cukup sampai pemasukan berikutnya.'**
  String get message124;

  /// Indonesian UI source: Durasi perencanaan
  ///
  /// In id, this message translates to:
  /// **'Durasi perencanaan'**
  String get message125;

  /// Indonesian UI source: Edit Profil
  ///
  /// In id, this message translates to:
  /// **'Edit Profil'**
  String get message126;

  /// Indonesian UI source: Edit Transaksi
  ///
  /// In id, this message translates to:
  /// **'Edit Transaksi'**
  String get message127;

  /// Indonesian UI source: Email (tidak dapat diubah)
  ///
  /// In id, this message translates to:
  /// **'Email (tidak dapat diubah)'**
  String get message128;

  /// Indonesian UI source: Email Terverifikasi
  ///
  /// In id, this message translates to:
  /// **'Email Terverifikasi'**
  String get message129;

  /// Indonesian UI source: Email wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Email wajib diisi.'**
  String get message130;

  /// Indonesian UI source: English · segera hadir
  ///
  /// In id, this message translates to:
  /// **'English · segera hadir'**
  String get message131;

  /// Indonesian UI source: Estimasi Simulasi
  ///
  /// In id, this message translates to:
  /// **'Estimasi Simulasi'**
  String get message132;

  /// Indonesian UI source: Estimasi ketahanan dana berdasarkan transaksi.
  ///
  /// In id, this message translates to:
  /// **'Estimasi ketahanan dana berdasarkan transaksi.'**
  String get message133;

  /// Indonesian UI source: Filter kategori
  ///
  /// In id, this message translates to:
  /// **'Filter kategori'**
  String get message134;

  /// Indonesian UI source: Form belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Form belum tersedia.'**
  String get message135;

  /// Indonesian UI source: Foto pada preview lokal
  ///
  /// In id, this message translates to:
  /// **'Foto pada preview lokal'**
  String get message136;

  /// Indonesian UI source: Gagal memuat jawaban.
  ///
  /// In id, this message translates to:
  /// **'Gagal memuat jawaban.'**
  String get message137;

  /// Indonesian UI source: Gagal terhubung. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Gagal terhubung. Coba lagi.'**
  String get message138;

  /// Indonesian UI source: Gagal terhubung. Periksa koneksi lalu coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Gagal terhubung. Periksa koneksi lalu coba lagi.'**
  String get message139;

  /// Indonesian UI source: Ganti Kata Sandi Baru
  ///
  /// In id, this message translates to:
  /// **'Ganti Kata Sandi Baru'**
  String get message140;

  /// Indonesian UI source: Ganti ke area manual
  ///
  /// In id, this message translates to:
  /// **'Ganti ke area manual'**
  String get message141;

  /// Indonesian UI source: Grafik Pengeluaran
  ///
  /// In id, this message translates to:
  /// **'Grafik Pengeluaran'**
  String get message142;

  /// Indonesian UI source: Gunakan email lain
  ///
  /// In id, this message translates to:
  /// **'Gunakan email lain'**
  String get message143;

  /// Indonesian UI source: Gunakan foto contoh Figma
  ///
  /// In id, this message translates to:
  /// **'Gunakan foto contoh Figma'**
  String get message144;

  /// Indonesian UI source: Gunakan inisial nama
  ///
  /// In id, this message translates to:
  /// **'Gunakan inisial nama'**
  String get message145;

  /// Indonesian UI source: Gunakan kata sandi baru untuk masuk kembali.
  ///
  /// In id, this message translates to:
  /// **'Gunakan kata sandi baru untuk masuk kembali.'**
  String get message146;

  /// Indonesian UI source: Gunakan lokasi perangkat
  ///
  /// In id, this message translates to:
  /// **'Gunakan lokasi perangkat'**
  String get message147;

  /// Indonesian UI source: Gunakan minimal 8 karakter.
  ///
  /// In id, this message translates to:
  /// **'Gunakan minimal 8 karakter.'**
  String get message148;

  /// Indonesian UI source: Gunakan nominal rupiah bulat, maksimal 15 digit, tanpa nilai negatif.
  ///
  /// In id, this message translates to:
  /// **'Gunakan nominal rupiah bulat, maksimal 15 digit, tanpa nilai negatif.'**
  String get message149;

  /// Indonesian UI source: Halaman riwayat tidak valid. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Halaman riwayat tidak valid. Coba lagi.'**
  String get message150;

  /// Indonesian UI source: Halaman {p0} belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Halaman {p0} belum tersedia.'**
  String message151(String p0);

  /// Indonesian UI source: Halo, Teman Rantau
  ///
  /// In id, this message translates to:
  /// **'Halo, Teman Rantau'**
  String get message152;

  /// Indonesian UI source: Halo, {p0}
  ///
  /// In id, this message translates to:
  /// **'Halo, {p0}'**
  String message153(String p0);

  /// Indonesian UI source: Hapus
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get message154;

  /// Indonesian UI source: Hapus Filter
  ///
  /// In id, this message translates to:
  /// **'Hapus Filter'**
  String get message155;

  /// Indonesian UI source: Hapus Pengingat
  ///
  /// In id, this message translates to:
  /// **'Hapus Pengingat'**
  String get message156;

  /// Indonesian UI source: Hapus Tagihan
  ///
  /// In id, this message translates to:
  /// **'Hapus Tagihan'**
  String get message157;

  /// Indonesian UI source: Hapus Transaksi
  ///
  /// In id, this message translates to:
  /// **'Hapus Transaksi'**
  String get message158;

  /// Indonesian UI source: Hapus kewajiban {p0}
  ///
  /// In id, this message translates to:
  /// **'Hapus kewajiban {p0}'**
  String message159(String p0);

  /// Indonesian UI source: Hapus kewajiban?
  ///
  /// In id, this message translates to:
  /// **'Hapus kewajiban?'**
  String get message160;

  /// Indonesian UI source: Hapus pengingat?
  ///
  /// In id, this message translates to:
  /// **'Hapus pengingat?'**
  String get message161;

  /// Indonesian UI source: Hapus tagihan?
  ///
  /// In id, this message translates to:
  /// **'Hapus tagihan?'**
  String get message162;

  /// Indonesian UI source: Hapus transaksi?
  ///
  /// In id, this message translates to:
  /// **'Hapus transaksi?'**
  String get message163;

  /// Indonesian UI source: Hapus {p0}
  ///
  /// In id, this message translates to:
  /// **'Hapus {p0}'**
  String message164(String p0);

  /// Indonesian UI source: Harga belum tersedia
  ///
  /// In id, this message translates to:
  /// **'Harga belum tersedia'**
  String get message165;

  /// Indonesian UI source: Hari ini
  ///
  /// In id, this message translates to:
  /// **'Hari ini'**
  String get message166;

  /// Indonesian UI source: Histori Transaksi
  ///
  /// In id, this message translates to:
  /// **'Histori Transaksi'**
  String get message167;

  /// Indonesian UI source: Hitung
  ///
  /// In id, this message translates to:
  /// **'Hitung'**
  String get message168;

  /// Indonesian UI source: Ikuti tanggal pemasukan
  ///
  /// In id, this message translates to:
  /// **'Ikuti tanggal pemasukan'**
  String get message169;

  /// Indonesian UI source: Ilustrasi desain · bukan foto tempat ini
  ///
  /// In id, this message translates to:
  /// **'Ilustrasi desain · bukan foto tempat ini'**
  String get message170;

  /// Indonesian UI source: Informasi dari Google Maps dapat berubah.
  ///
  /// In id, this message translates to:
  /// **'Informasi dari Google Maps dapat berubah.'**
  String get message171;

  /// Indonesian UI source: Informasi perlindungan data
  ///
  /// In id, this message translates to:
  /// **'Informasi perlindungan data'**
  String get message172;

  /// Indonesian UI source: Ingat saya
  ///
  /// In id, this message translates to:
  /// **'Ingat saya'**
  String get message173;

  /// Indonesian UI source: Ingatkan
  ///
  /// In id, this message translates to:
  /// **'Ingatkan'**
  String get message174;

  /// Indonesian UI source: Ingatkan tepat waktu
  ///
  /// In id, this message translates to:
  /// **'Ingatkan tepat waktu'**
  String get message175;

  /// Indonesian UI source: Ingatkan {p0} menit sebelumnya
  ///
  /// In id, this message translates to:
  /// **'Ingatkan {count0, plural, other{{p0}}} menit sebelumnya'**
  String message176(String p0, num count0);

  /// Indonesian UI source: Ini hanya simulasi. Perilaku belanja aktual akan menentukan hasil. Tidak ada transaksi yang disimpan.
  ///
  /// In id, this message translates to:
  /// **'Ini hanya simulasi. Perilaku belanja aktual akan menentukan hasil. Tidak ada transaksi yang disimpan.'**
  String get message177;

  /// Indonesian UI source: Ini transaksi pelunasan tagihan. Hanya catatan yang dapat diubah; transaksi tidak dapat dihapus.
  ///
  /// In id, this message translates to:
  /// **'Ini transaksi pelunasan tagihan. Hanya catatan yang dapat diubah; transaksi tidak dapat dihapus.'**
  String get message178;

  /// Indonesian UI source: Insight keuangan mingguan
  ///
  /// In id, this message translates to:
  /// **'Insight keuangan mingguan'**
  String get message179;

  /// Indonesian UI source: Isi Financial Setup untuk melihat dana tersedia dan batas harian.
  ///
  /// In id, this message translates to:
  /// **'Isi Financial Setup untuk melihat dana tersedia dan batas harian.'**
  String get message180;

  /// Indonesian UI source: Isi judul pengingat, maksimal 100 karakter.
  ///
  /// In id, this message translates to:
  /// **'Isi judul pengingat, maksimal 100 karakter.'**
  String get message181;

  /// Indonesian UI source: Isi judul tagihan, maksimal 100 karakter.
  ///
  /// In id, this message translates to:
  /// **'Isi judul tagihan, maksimal 100 karakter.'**
  String get message182;

  /// Indonesian UI source: Isi nama (maksimal 100 karakter).
  ///
  /// In id, this message translates to:
  /// **'Isi nama (maksimal 100 karakter).'**
  String get message183;

  /// Indonesian UI source: Isi nama area antara 2–120 karakter.
  ///
  /// In id, this message translates to:
  /// **'Isi nama area antara 2–120 karakter.'**
  String get message184;

  /// Indonesian UI source: Isian belum disimpan. Kamu dapat melanjutkan pengaturan sekarang.
  ///
  /// In id, this message translates to:
  /// **'Isian belum disimpan. Kamu dapat melanjutkan pengaturan sekarang.'**
  String get message185;

  /// Indonesian UI source: Izin lokasi belum diberikan. Kamu tetap bisa mencari dengan memilih area secara manual.
  ///
  /// In id, this message translates to:
  /// **'Izin lokasi belum diberikan. Kamu tetap bisa mencari dengan memilih area secara manual.'**
  String get message186;

  /// Indonesian UI source: Izin lokasi dinonaktifkan. Kamu bisa mengubahnya di pengaturan atau memilih area secara manual.
  ///
  /// In id, this message translates to:
  /// **'Izin lokasi dinonaktifkan. Kamu bisa mengubahnya di pengaturan atau memilih area secara manual.'**
  String get message187;

  /// Indonesian UI source: Izinkan Lokasi
  ///
  /// In id, this message translates to:
  /// **'Izinkan Lokasi'**
  String get message188;

  /// Indonesian UI source: Jadwal dan aktivitas yang perlu diingat.
  ///
  /// In id, this message translates to:
  /// **'Jadwal dan aktivitas yang perlu diingat.'**
  String get message189;

  /// Indonesian UI source: Jangan Dihitung Dua Kali
  ///
  /// In id, this message translates to:
  /// **'Jangan Dihitung Dua Kali'**
  String get message190;

  /// Indonesian UI source: Jangan sampai lupa kebutuhan wajib.
  ///
  /// In id, this message translates to:
  /// **'Jangan sampai lupa kebutuhan wajib.'**
  String get message191;

  /// Indonesian UI source: Jarak dari lokasi
  ///
  /// In id, this message translates to:
  /// **'Jarak dari lokasi'**
  String get message192;

  /// Indonesian UI source: Jatuh Tempo
  ///
  /// In id, this message translates to:
  /// **'Jatuh Tempo'**
  String get message193;

  /// Indonesian UI source: Jatuh tempo
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo '**
  String get message194;

  /// Indonesian UI source: Jatuh tempo (opsional)
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo (opsional)'**
  String get message195;

  /// Indonesian UI source: Jatuh tempo harus pada atau sebelum akhir periode.
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo harus pada atau sebelum akhir periode.'**
  String get message196;

  /// Indonesian UI source: Jatuh tempo kewajiban
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo kewajiban'**
  String get message197;

  /// Indonesian UI source: Jatuh tempo tagihan
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo tagihan'**
  String get message198;

  /// Indonesian UI source: Jatuh tempo {p0}
  ///
  /// In id, this message translates to:
  /// **'Jatuh tempo {p0}'**
  String message199(String p0);

  /// Indonesian UI source: Jawaban Rantau
  ///
  /// In id, this message translates to:
  /// **'Jawaban Rantau'**
  String get message200;

  /// Indonesian UI source: Jika alamat ini terdaftar, instruksi pemulihan akan dikirim. Periksa kotak masuk dan folder spam.
  ///
  /// In id, this message translates to:
  /// **'Jika alamat ini terdaftar, instruksi pemulihan akan dikirim. Periksa kotak masuk dan folder spam.'**
  String get message201;

  /// Indonesian UI source: Jika belanja {p0} per hari
  ///
  /// In id, this message translates to:
  /// **'Jika belanja {p0} per hari'**
  String message202(String p0);

  /// Indonesian UI source: Jika belum tahu tanggal pemasukan, akhir periode mengikuti durasi yang dipilih.
  ///
  /// In id, this message translates to:
  /// **'Jika belum tahu tanggal pemasukan, akhir periode mengikuti durasi yang dipilih.'**
  String get message203;

  /// Indonesian UI source: Jika pemasukan tidak teratur, tentukan berapa hari uangmu ingin bertahan.
  ///
  /// In id, this message translates to:
  /// **'Jika pemasukan tidak teratur, tentukan berapa hari uangmu ingin bertahan.'**
  String get message204;

  /// Indonesian UI source: Jika {p0} terdaftar, token reset sudah dikirim ke email itu. Token berlaku 30 menit.
  ///
  /// In id, this message translates to:
  /// **'Jika {p0} terdaftar, token reset sudah dikirim ke email itu. Token berlaku 30 menit.'**
  String message205(String p0);

  /// Indonesian UI source: Judul
  ///
  /// In id, this message translates to:
  /// **'Judul'**
  String get message206;

  /// Indonesian UI source: Jumlah kewajiban dan cadangan melebihi dana yang tersedia.
  ///
  /// In id, this message translates to:
  /// **'Jumlah kewajiban dan cadangan melebihi dana yang tersedia.'**
  String get message207;

  /// Indonesian UI source: Jumlahkan sisa cash, bank, dan e-wallet. Jangan masukkan uang yang sudah dibelanjakan.
  ///
  /// In id, this message translates to:
  /// **'Jumlahkan sisa cash, bank, dan e-wallet. Jangan masukkan uang yang sudah dibelanjakan.'**
  String get message208;

  /// Indonesian UI source: Kalau beli Rp
  ///
  /// In id, this message translates to:
  /// **'Kalau beli Rp'**
  String get message209;

  /// Indonesian UI source: Kalau beli barang Rp300 ribu, uangku masih cukup?
  ///
  /// In id, this message translates to:
  /// **'Kalau beli barang Rp300 ribu, uangku masih cukup?'**
  String get message210;

  /// Indonesian UI source: Kata Sandi
  ///
  /// In id, this message translates to:
  /// **'Kata Sandi'**
  String get message211;

  /// Indonesian UI source: Kata Sandi Baru
  ///
  /// In id, this message translates to:
  /// **'Kata Sandi Baru'**
  String get message212;

  /// Indonesian UI source: Kata Sandi Diperbarui
  ///
  /// In id, this message translates to:
  /// **'Kata Sandi Diperbarui'**
  String get message213;

  /// Indonesian UI source: Kata sandi
  ///
  /// In id, this message translates to:
  /// **'Kata sandi'**
  String get message214;

  /// Indonesian UI source: Kata sandi baru
  ///
  /// In id, this message translates to:
  /// **'Kata sandi baru'**
  String get message215;

  /// Indonesian UI source: Kata sandi belum sama.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi belum sama.'**
  String get message216;

  /// Indonesian UI source: Kata sandi diperbarui. Masuk dengan kata sandi baru.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi diperbarui. Masuk dengan kata sandi baru.'**
  String get message217;

  /// Indonesian UI source: Kata sandi maksimal 128 karakter.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi maksimal 128 karakter.'**
  String get message218;

  /// Indonesian UI source: Kata sandi minimal 15 karakter.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi minimal 15 karakter.'**
  String get message219;

  /// Indonesian UI source: Kata sandi tidak boleh mengandung spasi.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi tidak boleh mengandung spasi.'**
  String get message220;

  /// Indonesian UI source: Kata sandi wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Kata sandi wajib diisi.'**
  String get message221;

  /// Indonesian UI source: Kategori
  ///
  /// In id, this message translates to:
  /// **'Kategori'**
  String get message222;

  /// Indonesian UI source: Kategori belum dapat dimuat. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Kategori belum dapat dimuat. Coba lagi.'**
  String get message223;

  /// Indonesian UI source: Kategori dipilih
  ///
  /// In id, this message translates to:
  /// **'Kategori dipilih'**
  String get message224;

  /// Indonesian UI source: Kebutuhan Harian
  ///
  /// In id, this message translates to:
  /// **'Kebutuhan Harian'**
  String get message225;

  /// Indonesian UI source: Keluar
  ///
  /// In id, this message translates to:
  /// **'Keluar'**
  String get message226;

  /// Indonesian UI source: Keluar dari pengaturan?
  ///
  /// In id, this message translates to:
  /// **'Keluar dari pengaturan?'**
  String get message227;

  /// Indonesian UI source: Kembali
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get message228;

  /// Indonesian UI source: Kembali ke Login
  ///
  /// In id, this message translates to:
  /// **'Kembali ke Login'**
  String get message229;

  /// Indonesian UI source: Kesehatan
  ///
  /// In id, this message translates to:
  /// **'Kesehatan'**
  String get message230;

  /// Indonesian UI source: Ketahanan Dana Tetap
  ///
  /// In id, this message translates to:
  /// **'Ketahanan Dana Tetap'**
  String get message231;

  /// Indonesian UI source: Keuangan
  ///
  /// In id, this message translates to:
  /// **'Keuangan'**
  String get message232;

  /// Indonesian UI source: Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Kewajiban'**
  String get message233;

  /// Indonesian UI source: Kewajiban & Dana Cadangan
  ///
  /// In id, this message translates to:
  /// **'Kewajiban & Dana Cadangan'**
  String get message234;

  /// Indonesian UI source: Kewajiban Rutin
  ///
  /// In id, this message translates to:
  /// **'Kewajiban Rutin'**
  String get message235;

  /// Indonesian UI source: Kewajiban Terdekat
  ///
  /// In id, this message translates to:
  /// **'Kewajiban Terdekat'**
  String get message236;

  /// Indonesian UI source: Kewajiban belum dibayar
  ///
  /// In id, this message translates to:
  /// **'Kewajiban belum dibayar'**
  String get message237;

  /// Indonesian UI source: Kewajiban utama
  ///
  /// In id, this message translates to:
  /// **'Kewajiban utama'**
  String get message238;

  /// Indonesian UI source: Kewajiban yang sudah dibayar tidak perlu dicadangkan lagi.
  ///
  /// In id, this message translates to:
  /// **'Kewajiban yang sudah dibayar tidak perlu dicadangkan lagi.'**
  String get message239;

  /// Indonesian UI source: Kewajiban {p0}
  ///
  /// In id, this message translates to:
  /// **'Kewajiban {p0}'**
  String message240(String p0);

  /// Indonesian UI source: Kirim
  ///
  /// In id, this message translates to:
  /// **'Kirim'**
  String get message241;

  /// Indonesian UI source: Kirim pesan
  ///
  /// In id, this message translates to:
  /// **'Kirim pesan'**
  String get message242;

  /// Indonesian UI source: Kirim token reset
  ///
  /// In id, this message translates to:
  /// **'Kirim token reset'**
  String get message243;

  /// Indonesian UI source: Kirim ulang dalam {p0} detik
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang dalam {count0, plural, other{{p0}}} detik'**
  String message244(String p0, num count0);

  /// Indonesian UI source: Kirim ulang tautan
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang tautan'**
  String get message245;

  /// Indonesian UI source: Kirim ulang token
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang token'**
  String get message246;

  /// Indonesian UI source: Kisaran Harga
  ///
  /// In id, this message translates to:
  /// **'Kisaran Harga'**
  String get message247;

  /// Indonesian UI source: Kisaran harga dari penyedia bukan harga per porsi. Periksa harga langsung di tempat. Data menu dan jarak belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Kisaran harga dari penyedia bukan harga per porsi. Periksa harga langsung di tempat. Data menu dan jarak belum tersedia.'**
  String get message248;

  /// Indonesian UI source: Kondisi keuangan
  ///
  /// In id, this message translates to:
  /// **'Kondisi keuangan'**
  String get message249;

  /// Indonesian UI source: Koneksi atau layanan AI sedang bermasalah. Data keuanganmu tetap tersimpan.
  ///
  /// In id, this message translates to:
  /// **'Koneksi atau layanan AI sedang bermasalah. Data keuanganmu tetap tersimpan.'**
  String get message250;

  /// Indonesian UI source: Koneksi terlalu lama. Silakan coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Koneksi terlalu lama. Silakan coba lagi.'**
  String get message251;

  /// Indonesian UI source: Konfirmasi Kata Sandi
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi Kata Sandi'**
  String get message252;

  /// Indonesian UI source: Konfirmasi kata sandi baru
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi kata sandi baru'**
  String get message253;

  /// Indonesian UI source: Konfirmasi kata sandi berbeda.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi kata sandi berbeda.'**
  String get message254;

  /// Indonesian UI source: Konfirmasi kata sandi wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Konfirmasi kata sandi wajib diisi.'**
  String get message255;

  /// Indonesian UI source: Kota Perantauan
  ///
  /// In id, this message translates to:
  /// **'Kota Perantauan'**
  String get message256;

  /// Indonesian UI source: Kota perantauan wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Kota perantauan wajib diisi.'**
  String get message257;

  /// Indonesian UI source: Kuliah
  ///
  /// In id, this message translates to:
  /// **'Kuliah'**
  String get message258;

  /// Indonesian UI source: Lagi Nyari Makanan Murah?
  ///
  /// In id, this message translates to:
  /// **'Lagi Nyari Makanan Murah?'**
  String get message259;

  /// Indonesian UI source: Lainnya
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get message260;

  /// Indonesian UI source: Langkah {p0} dari 4
  ///
  /// In id, this message translates to:
  /// **'Langkah {p0} dari 4'**
  String message261(String p0);

  /// Indonesian UI source: Lanjut
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get message262;

  /// Indonesian UI source: Lanjut Mengisi
  ///
  /// In id, this message translates to:
  /// **'Lanjut Mengisi'**
  String get message263;

  /// Indonesian UI source: Lanjutkan Mengisi
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan Mengisi'**
  String get message264;

  /// Indonesian UI source: Lanjutkan Pengaturan
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan Pengaturan'**
  String get message265;

  /// Indonesian UI source: Layanan lokasi belum aktif. Aktifkan lokasi atau pilih area secara manual.
  ///
  /// In id, this message translates to:
  /// **'Layanan lokasi belum aktif. Aktifkan lokasi atau pilih area secara manual.'**
  String get message266;

  /// Indonesian UI source: Lebih Cepat Habis
  ///
  /// In id, this message translates to:
  /// **'Lebih Cepat Habis'**
  String get message267;

  /// Indonesian UI source: Lebih Lama {p0}
  ///
  /// In id, this message translates to:
  /// **'Lebih Lama {p0}'**
  String message268(String p0);

  /// Indonesian UI source: Lihat Safe-To-Spend
  ///
  /// In id, this message translates to:
  /// **'Lihat Safe-To-Spend'**
  String get message269;

  /// Indonesian UI source: Lihat Semuanya
  ///
  /// In id, this message translates to:
  /// **'Lihat Semuanya'**
  String get message270;

  /// Indonesian UI source: Lihat Simulasi
  ///
  /// In id, this message translates to:
  /// **'Lihat Simulasi'**
  String get message271;

  /// Indonesian UI source: Lihat dana tersedia dan batas harian sebelum menyimpan.
  ///
  /// In id, this message translates to:
  /// **'Lihat dana tersedia dan batas harian sebelum menyimpan.'**
  String get message272;

  /// Indonesian UI source: Lihat demo
  ///
  /// In id, this message translates to:
  /// **'Lihat demo'**
  String get message273;

  /// Indonesian UI source: Lihat detail →
  ///
  /// In id, this message translates to:
  /// **'Lihat detail →'**
  String get message274;

  /// Indonesian UI source: Lihat pratinjau
  ///
  /// In id, this message translates to:
  /// **'Lihat pratinjau'**
  String get message275;

  /// Indonesian UI source: Lihat rincian batas harianmu
  ///
  /// In id, this message translates to:
  /// **'Lihat rincian batas harianmu'**
  String get message276;

  /// Indonesian UI source: Lihat simulasi
  ///
  /// In id, this message translates to:
  /// **'Lihat simulasi'**
  String get message277;

  /// Indonesian UI source: Logo Rantau+
  ///
  /// In id, this message translates to:
  /// **'Logo Rantau+'**
  String get message278;

  /// Indonesian UI source: Lokasi belum berhasil diperoleh. Coba lagi atau pilih area secara manual.
  ///
  /// In id, this message translates to:
  /// **'Lokasi belum berhasil diperoleh. Coba lagi atau pilih area secara manual.'**
  String get message279;

  /// Indonesian UI source: Lokasi digunakan untuk menemukan tempat makan terdekat. Kamu bisa memilih area secara manual.
  ///
  /// In id, this message translates to:
  /// **'Lokasi digunakan untuk menemukan tempat makan terdekat. Kamu bisa memilih area secara manual.'**
  String get message280;

  /// Indonesian UI source: Lunas
  ///
  /// In id, this message translates to:
  /// **'Lunas'**
  String get message281;

  /// Indonesian UI source: Lunas ·
  ///
  /// In id, this message translates to:
  /// **'Lunas · '**
  String get message282;

  /// Indonesian UI source: Lupa Kata Sandi?
  ///
  /// In id, this message translates to:
  /// **'Lupa Kata Sandi?'**
  String get message283;

  /// Indonesian UI source: Lupa kata sandi
  ///
  /// In id, this message translates to:
  /// **'Lupa kata sandi'**
  String get message284;

  /// Indonesian UI source: Lupa kata sandi?
  ///
  /// In id, this message translates to:
  /// **'Lupa kata sandi?'**
  String get message285;

  /// Indonesian UI source: Maksimal 200 karakter.
  ///
  /// In id, this message translates to:
  /// **'Maksimal 200 karakter.'**
  String get message286;

  /// Indonesian UI source: Maksimal 50 kewajiban
  ///
  /// In id, this message translates to:
  /// **'Maksimal 50 kewajiban'**
  String get message287;

  /// Indonesian UI source: Masuk
  ///
  /// In id, this message translates to:
  /// **'Masuk'**
  String get message288;

  /// Indonesian UI source: Masuk atau daftar
  ///
  /// In id, this message translates to:
  /// **'Masuk atau daftar'**
  String get message289;

  /// Indonesian UI source: Masuk dengan akun lain
  ///
  /// In id, this message translates to:
  /// **'Masuk dengan akun lain'**
  String get message290;

  /// Indonesian UI source: Masuk kembali untuk melanjutkan.
  ///
  /// In id, this message translates to:
  /// **'Masuk kembali untuk melanjutkan.'**
  String get message291;

  /// Indonesian UI source: Masuk untuk bertanya tentang kondisi keuanganmu.
  ///
  /// In id, this message translates to:
  /// **'Masuk untuk bertanya tentang kondisi keuanganmu.'**
  String get message292;

  /// Indonesian UI source: Masuk untuk melanjutkan rencana keuanganmu.
  ///
  /// In id, this message translates to:
  /// **'Masuk untuk melanjutkan rencana keuanganmu.'**
  String get message293;

  /// Indonesian UI source: Masuk untuk melihat profilmu
  ///
  /// In id, this message translates to:
  /// **'Masuk untuk melihat profilmu'**
  String get message294;

  /// Indonesian UI source: Masuk untuk melihat rencanamu
  ///
  /// In id, this message translates to:
  /// **'Masuk untuk melihat rencanamu'**
  String get message295;

  /// Indonesian UI source: Masuk untuk melihat transaksimu
  ///
  /// In id, this message translates to:
  /// **'Masuk untuk melihat transaksimu'**
  String get message296;

  /// Indonesian UI source: Masukkan alamat email yang valid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan alamat email yang valid.'**
  String get message297;

  /// Indonesian UI source: Masukkan anggaran
  ///
  /// In id, this message translates to:
  /// **'Masukkan anggaran'**
  String get message298;

  /// Indonesian UI source: Masukkan anggaran lebih dari 0.
  ///
  /// In id, this message translates to:
  /// **'Masukkan anggaran lebih dari 0.'**
  String get message299;

  /// Indonesian UI source: Masukkan email akunmu. Kami akan mengirim instruksi untuk mengatur ulang kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email akunmu. Kami akan mengirim instruksi untuk mengatur ulang kata sandi.'**
  String get message300;

  /// Indonesian UI source: Masukkan email akunmu. Kami akan mengirim token reset.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email akunmu. Kami akan mengirim token reset.'**
  String get message301;

  /// Indonesian UI source: Masukkan email yang valid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan email yang valid.'**
  String get message302;

  /// Indonesian UI source: Masukkan jumlah sisa uang aktualmu saat ini, bukan total uang masuk bulan ini.
  ///
  /// In id, this message translates to:
  /// **'Masukkan jumlah sisa uang aktualmu saat ini, bukan total uang masuk bulan ini.'**
  String get message303;

  /// Indonesian UI source: Masukkan kata sandi
  ///
  /// In id, this message translates to:
  /// **'Masukkan kata sandi'**
  String get message304;

  /// Indonesian UI source: Masukkan kata sandi.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kata sandi.'**
  String get message305;

  /// Indonesian UI source: Masukkan nama kota yang valid, maksimal 100 karakter.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nama kota yang valid, maksimal 100 karakter.'**
  String get message306;

  /// Indonesian UI source: Masukkan nominal
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal'**
  String get message307;

  /// Indonesian UI source: Masukkan nominal lebih dari 0.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal lebih dari 0.'**
  String get message308;

  /// Indonesian UI source: Masukkan nominal lebih dari Rp0.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal lebih dari Rp0.'**
  String get message309;

  /// Indonesian UI source: Masukkan nominal rupiah yang valid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan nominal rupiah yang valid.'**
  String get message310;

  /// Indonesian UI source: Masukkan nomor WhatsApp yang valid (8–15 digit).
  ///
  /// In id, this message translates to:
  /// **'Masukkan nomor WhatsApp yang valid (8–15 digit).'**
  String get message311;

  /// Indonesian UI source: Masukkan tautan atau token pemulihan yang valid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan tautan atau token pemulihan yang valid.'**
  String get message312;

  /// Indonesian UI source: Masukkan tautan atau token verifikasi yang valid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan tautan atau token verifikasi yang valid.'**
  String get message313;

  /// Indonesian UI source: Masukkan token reset.
  ///
  /// In id, this message translates to:
  /// **'Masukkan token reset.'**
  String get message314;

  /// Indonesian UI source: Mau cek batas harian atau coba simulasi belanja?
  ///
  /// In id, this message translates to:
  /// **'Mau cek batas harian atau coba simulasi belanja?'**
  String get message315;

  /// Indonesian UI source: Memeriksa pengaturan keuangan
  ///
  /// In id, this message translates to:
  /// **'Memeriksa pengaturan keuangan'**
  String get message316;

  /// Indonesian UI source: Memeriksa pengaturan…
  ///
  /// In id, this message translates to:
  /// **'Memeriksa pengaturan…'**
  String get message317;

  /// Indonesian UI source: Memproses
  ///
  /// In id, this message translates to:
  /// **'Memproses'**
  String get message318;

  /// Indonesian UI source: Memproses…
  ///
  /// In id, this message translates to:
  /// **'Memproses…'**
  String get message319;

  /// Indonesian UI source: Memuat form
  ///
  /// In id, this message translates to:
  /// **'Memuat form'**
  String get message320;

  /// Indonesian UI source: Memuat jawaban
  ///
  /// In id, this message translates to:
  /// **'Memuat jawaban'**
  String get message321;

  /// Indonesian UI source: Memuat keuangan
  ///
  /// In id, this message translates to:
  /// **'Memuat keuangan'**
  String get message322;

  /// Indonesian UI source: Memuat sesi
  ///
  /// In id, this message translates to:
  /// **'Memuat sesi'**
  String get message323;

  /// Indonesian UI source: Memuat transaksi
  ///
  /// In id, this message translates to:
  /// **'Memuat transaksi'**
  String get message324;

  /// Indonesian UI source: Memuat…
  ///
  /// In id, this message translates to:
  /// **'Memuat…'**
  String get message325;

  /// Indonesian UI source: Memulihkan sesi…
  ///
  /// In id, this message translates to:
  /// **'Memulihkan sesi…'**
  String get message326;

  /// Indonesian UI source: Mendatang
  ///
  /// In id, this message translates to:
  /// **'Mendatang'**
  String get message327;

  /// Indonesian UI source: Mengambil informasi keuangan yang diperlukan.
  ///
  /// In id, this message translates to:
  /// **'Mengambil informasi keuangan yang diperlukan.'**
  String get message328;

  /// Indonesian UI source: Mengambil lokasi…
  ///
  /// In id, this message translates to:
  /// **'Mengambil lokasi…'**
  String get message329;

  /// Indonesian UI source: Mengikuti tanggal pemasukan
  ///
  /// In id, this message translates to:
  /// **'Mengikuti tanggal pemasukan'**
  String get message330;

  /// Indonesian UI source: Mengikuti tanggal pemasukan pada periode aktif.
  ///
  /// In id, this message translates to:
  /// **'Mengikuti tanggal pemasukan pada periode aktif.'**
  String get message331;

  /// Indonesian UI source: Menunggu jawaban AI
  ///
  /// In id, this message translates to:
  /// **'Menunggu jawaban AI'**
  String get message332;

  /// Indonesian UI source: Minimal 15 karakter
  ///
  /// In id, this message translates to:
  /// **'Minimal 15 karakter'**
  String get message333;

  /// Indonesian UI source: Minimal 8 karakter
  ///
  /// In id, this message translates to:
  /// **'Minimal 8 karakter'**
  String get message334;

  /// Indonesian UI source: Muat transaksi berikutnya
  ///
  /// In id, this message translates to:
  /// **'Muat transaksi berikutnya'**
  String get message335;

  /// Indonesian UI source: Muat ulang ringkasan
  ///
  /// In id, this message translates to:
  /// **'Muat ulang ringkasan'**
  String get message336;

  /// Indonesian UI source: Mulai
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get message337;

  /// Indonesian UI source: Mulai dari sisa uang yang benar-benar kamu miliki. Kami bantu mengatur agar cukup selama periode yang dipilih.
  ///
  /// In id, this message translates to:
  /// **'Mulai dari sisa uang yang benar-benar kamu miliki. Kami bantu mengatur agar cukup selama periode yang dipilih.'**
  String get message338;

  /// Indonesian UI source: Mulai perjalanan keuanganmu dengan akun baru.
  ///
  /// In id, this message translates to:
  /// **'Mulai perjalanan keuanganmu dengan akun baru.'**
  String get message339;

  /// Indonesian UI source: Mulai {p0}
  ///
  /// In id, this message translates to:
  /// **'Mulai {p0}'**
  String message340(String p0);

  /// Indonesian UI source: Nama Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Nama Kewajiban'**
  String get message341;

  /// Indonesian UI source: Nama Lengkap
  ///
  /// In id, this message translates to:
  /// **'Nama Lengkap'**
  String get message342;

  /// Indonesian UI source: Nama akun belum dimuat · Coba lagi
  ///
  /// In id, this message translates to:
  /// **'Nama akun belum dimuat · Coba lagi'**
  String get message343;

  /// Indonesian UI source: Nama kewajiban
  ///
  /// In id, this message translates to:
  /// **'Nama kewajiban'**
  String get message344;

  /// Indonesian UI source: Nama kewajiban wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Nama kewajiban wajib diisi.'**
  String get message345;

  /// Indonesian UI source: Nama lengkap wajib diisi.
  ///
  /// In id, this message translates to:
  /// **'Nama lengkap wajib diisi.'**
  String get message346;

  /// Indonesian UI source: Nama lengkapmu
  ///
  /// In id, this message translates to:
  /// **'Nama lengkapmu'**
  String get message347;

  /// Indonesian UI source: Nama maksimal 100 karakter.
  ///
  /// In id, this message translates to:
  /// **'Nama maksimal 100 karakter.'**
  String get message348;

  /// Indonesian UI source: Nama mengandung karakter yang tidak valid.
  ///
  /// In id, this message translates to:
  /// **'Nama mengandung karakter yang tidak valid.'**
  String get message349;

  /// Indonesian UI source: Nasi, warung, ayam geprek…
  ///
  /// In id, this message translates to:
  /// **'Nasi, warung, ayam geprek…'**
  String get message350;

  /// Indonesian UI source: Nominal
  ///
  /// In id, this message translates to:
  /// **'Nominal'**
  String get message351;

  /// Indonesian UI source: Nominal Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Nominal Kewajiban'**
  String get message352;

  /// Indonesian UI source: Nominal dan kategori akan diperhitungkan otomatis.
  ///
  /// In id, this message translates to:
  /// **'Nominal dan kategori akan diperhitungkan otomatis.'**
  String get message353;

  /// Indonesian UI source: Nominal harus berupa rupiah bulat lebih dari 0.
  ///
  /// In id, this message translates to:
  /// **'Nominal harus berupa rupiah bulat lebih dari 0.'**
  String get message354;

  /// Indonesian UI source: Nominal harus lebih dari Rp0.
  ///
  /// In id, this message translates to:
  /// **'Nominal harus lebih dari Rp0.'**
  String get message355;

  /// Indonesian UI source: Nominal kewajiban
  ///
  /// In id, this message translates to:
  /// **'Nominal kewajiban'**
  String get message356;

  /// Indonesian UI source: Nominal simulasi
  ///
  /// In id, this message translates to:
  /// **'Nominal simulasi'**
  String get message357;

  /// Indonesian UI source: Nominal wajib diisi, termasuk jika Rp0.
  ///
  /// In id, this message translates to:
  /// **'Nominal wajib diisi, termasuk jika Rp0.'**
  String get message358;

  /// Indonesian UI source: Nomor WhatsApp (opsional)
  ///
  /// In id, this message translates to:
  /// **'Nomor WhatsApp (opsional)'**
  String get message359;

  /// Indonesian UI source: Notifikasi
  ///
  /// In id, this message translates to:
  /// **'Notifikasi'**
  String get message360;

  /// Indonesian UI source: Panduan Rantau+ · {p0}
  ///
  /// In id, this message translates to:
  /// **'Panduan Rantau+ · {p0}'**
  String message361(String p0);

  /// Indonesian UI source: Pastikan informasi akun tetap akurat.
  ///
  /// In id, this message translates to:
  /// **'Pastikan informasi akun tetap akurat.'**
  String get message362;

  /// Indonesian UI source: Pemasukan
  ///
  /// In id, this message translates to:
  /// **'Pemasukan'**
  String get message363;

  /// Indonesian UI source: Pemasukan berikutnya {p0} ({p1} hari lagi)
  ///
  /// In id, this message translates to:
  /// **'Pemasukan berikutnya {p0} ({count1, plural, other{{p1}}} hari lagi)'**
  String message364(String p0, String p1, num count1);

  /// Indonesian UI source: Pemasukan berikutnya {p0} hari lagi.
  ///
  /// In id, this message translates to:
  /// **'Pemasukan berikutnya {count0, plural, other{{p0}}} hari lagi.'**
  String message365(String p0, num count0);

  /// Indonesian UI source: Pemasukan berikutnya {p0} · {p1} hari lagi
  ///
  /// In id, this message translates to:
  /// **'Pemasukan berikutnya {p0} · {count1, plural, other{{p1}}} hari lagi'**
  String message366(String p0, String p1, num count1);

  /// Indonesian UI source: Pencarian maksimal 120 karakter.
  ///
  /// In id, this message translates to:
  /// **'Pencarian maksimal 120 karakter.'**
  String get message367;

  /// Indonesian UI source: Pencarian menggunakan AI Rantau dan kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.
  ///
  /// In id, this message translates to:
  /// **'Pencarian menggunakan AI Rantau dan kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.'**
  String get message368;

  /// Indonesian UI source: Pencarian tempat makan belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Pencarian tempat makan belum tersedia.'**
  String get message369;

  /// Indonesian UI source: Pengaturan
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get message370;

  /// Indonesian UI source: Pengeluaran
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran'**
  String get message371;

  /// Indonesian UI source: Pengeluaran per Hari
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran per Hari'**
  String get message372;

  /// Indonesian UI source: Pengeluaran wajib yang belum lunas.
  ///
  /// In id, this message translates to:
  /// **'Pengeluaran wajib yang belum lunas.'**
  String get message373;

  /// Indonesian UI source: Pengingat
  ///
  /// In id, this message translates to:
  /// **'Pengingat'**
  String get message374;

  /// Indonesian UI source: Pengingat belum tersedia untuk disimpan saat ini.
  ///
  /// In id, this message translates to:
  /// **'Pengingat belum tersedia untuk disimpan saat ini.'**
  String get message375;

  /// Indonesian UI source: Pengingat harian
  ///
  /// In id, this message translates to:
  /// **'Pengingat harian'**
  String get message376;

  /// Indonesian UI source: Pengingat {p0} akan dihapus.
  ///
  /// In id, this message translates to:
  /// **'Pengingat {p0} akan dihapus.'**
  String message377(String p0);

  /// Indonesian UI source: Pengulangan
  ///
  /// In id, this message translates to:
  /// **'Pengulangan'**
  String get message378;

  /// Indonesian UI source: Penyimpanan preferensi belum tersedia dari server.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan preferensi belum tersedia dari server.'**
  String get message379;

  /// Indonesian UI source: Penyimpanan profil dan preferensi belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan profil dan preferensi belum tersedia.'**
  String get message380;

  /// Indonesian UI source: Penyimpanan sesi belum dapat diakses. Silakan coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan sesi belum dapat diakses. Silakan coba lagi.'**
  String get message381;

  /// Indonesian UI source: Penyimpanan sesi gagal diakses. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan sesi gagal diakses. Coba lagi.'**
  String get message382;

  /// Indonesian UI source: Perbarui nama dan data pribadi.
  ///
  /// In id, this message translates to:
  /// **'Perbarui nama dan data pribadi.'**
  String get message383;

  /// Indonesian UI source: Perhatikan pola belanjamu agar dana cukup sampai pemasukan berikutnya.
  ///
  /// In id, this message translates to:
  /// **'Perhatikan pola belanjamu agar dana cukup sampai pemasukan berikutnya.'**
  String get message384;

  /// Indonesian UI source: Periksa Alokasi Dana
  ///
  /// In id, this message translates to:
  /// **'Periksa Alokasi Dana'**
  String get message385;

  /// Indonesian UI source: Periksa Emailmu
  ///
  /// In id, this message translates to:
  /// **'Periksa Emailmu'**
  String get message386;

  /// Indonesian UI source: Periksa Safe-to-Spend
  ///
  /// In id, this message translates to:
  /// **'Periksa Safe-to-Spend'**
  String get message387;

  /// Indonesian UI source: Periksa angka sebelum mulai menggunakan RANTAU+.
  ///
  /// In id, this message translates to:
  /// **'Periksa angka sebelum mulai menggunakan RANTAU+.'**
  String get message388;

  /// Indonesian UI source: Periksa emailmu
  ///
  /// In id, this message translates to:
  /// **'Periksa emailmu'**
  String get message389;

  /// Indonesian UI source: Periksa folder spam jika email belum terlihat. Jika sudah memiliki akun, pilih Masuk di bawah.
  ///
  /// In id, this message translates to:
  /// **'Periksa folder spam jika email belum terlihat. Jika sudah memiliki akun, pilih Masuk di bawah.'**
  String get message390;

  /// Indonesian UI source: Periksa kolom yang ditandai, lalu coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Periksa kolom yang ditandai, lalu coba lagi.'**
  String get message391;

  /// Indonesian UI source: Periode Perencanaan
  ///
  /// In id, this message translates to:
  /// **'Periode Perencanaan'**
  String get message392;

  /// Indonesian UI source: Perkiraan aman untuk hari ini.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan aman untuk hari ini.'**
  String get message393;

  /// Indonesian UI source: Permintaan belum berhasil. Silakan coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Permintaan belum berhasil. Silakan coba lagi.'**
  String get message394;

  /// Indonesian UI source: Permintaan gagal. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Permintaan gagal. Coba lagi.'**
  String get message395;

  /// Indonesian UI source: Permintaan pendaftaran untuk {p0} telah diterima. Salin tautan verifikasi dari emailmu, lalu tempel di bawah.
  ///
  /// In id, this message translates to:
  /// **'Permintaan pendaftaran untuk {p0} telah diterima. Salin tautan verifikasi dari emailmu, lalu tempel di bawah.'**
  String message396(String p0);

  /// Indonesian UI source: Permintaan tautan verifikasi telah dikirim.
  ///
  /// In id, this message translates to:
  /// **'Permintaan tautan verifikasi telah dikirim.'**
  String get message397;

  /// Indonesian UI source: Persetujuan diperlukan untuk melanjutkan.
  ///
  /// In id, this message translates to:
  /// **'Persetujuan diperlukan untuk melanjutkan.'**
  String get message398;

  /// Indonesian UI source: Pertanyaan maksimal 1000 karakter.
  ///
  /// In id, this message translates to:
  /// **'Pertanyaan maksimal 1000 karakter.'**
  String get message399;

  /// Indonesian UI source: Perubahan profil belum tersedia dari server. Data akun tetap bisa dilihat.
  ///
  /// In id, this message translates to:
  /// **'Perubahan profil belum tersedia dari server. Data akun tetap bisa dilihat.'**
  String get message400;

  /// Indonesian UI source: Perubahan transaksi belum disimpan.
  ///
  /// In id, this message translates to:
  /// **'Perubahan transaksi belum disimpan.'**
  String get message401;

  /// Indonesian UI source: Perubahan yang belum disimpan akan hilang.
  ///
  /// In id, this message translates to:
  /// **'Perubahan yang belum disimpan akan hilang.'**
  String get message402;

  /// Indonesian UI source: Pilih
  ///
  /// In id, this message translates to:
  /// **'Pilih'**
  String get message403;

  /// Indonesian UI source: Pilih area secara manual
  ///
  /// In id, this message translates to:
  /// **'Pilih area secara manual'**
  String get message404;

  /// Indonesian UI source: Pilih jatuh tempo
  ///
  /// In id, this message translates to:
  /// **'Pilih jatuh tempo'**
  String get message405;

  /// Indonesian UI source: Pilih kategori
  ///
  /// In id, this message translates to:
  /// **'Pilih kategori'**
  String get message406;

  /// Indonesian UI source: Pilih kategori pengingat.
  ///
  /// In id, this message translates to:
  /// **'Pilih kategori pengingat.'**
  String get message407;

  /// Indonesian UI source: Pilih kategori terlebih dahulu.
  ///
  /// In id, this message translates to:
  /// **'Pilih kategori terlebih dahulu.'**
  String get message408;

  /// Indonesian UI source: Pilih pengingat yang kamu butuhkan.
  ///
  /// In id, this message translates to:
  /// **'Pilih pengingat yang kamu butuhkan.'**
  String get message409;

  /// Indonesian UI source: Pilih sumber pemasukan
  ///
  /// In id, this message translates to:
  /// **'Pilih sumber pemasukan'**
  String get message410;

  /// Indonesian UI source: Pilih tanggal
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal'**
  String get message411;

  /// Indonesian UI source: Pilih tanggal dan waktu yang belum lewat.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal dan waktu yang belum lewat.'**
  String get message412;

  /// Indonesian UI source: Pilih tanggal jatuh tempo
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal jatuh tempo'**
  String get message413;

  /// Indonesian UI source: Pilih tanggal jatuh tempo.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal jatuh tempo.'**
  String get message414;

  /// Indonesian UI source: Pilih tanggal pada atau sebelum pemasukan.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal pada atau sebelum pemasukan.'**
  String get message415;

  /// Indonesian UI source: Pilih tanggal pemasukan
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal pemasukan'**
  String get message416;

  /// Indonesian UI source: Pilih tanggal pemasukan.
  ///
  /// In id, this message translates to:
  /// **'Pilih tanggal pemasukan.'**
  String get message417;

  /// Indonesian UI source: Pilihan makan berdasarkan anggaran dan lokasi.
  ///
  /// In id, this message translates to:
  /// **'Pilihan makan berdasarkan anggaran dan lokasi.'**
  String get message418;

  /// Indonesian UI source: Pola belanja saat ini berpotensi membuat dana habis sebelum target.
  ///
  /// In id, this message translates to:
  /// **'Pola belanja saat ini berpotensi membuat dana habis sebelum target.'**
  String get message419;

  /// Indonesian UI source: Pola belanja saat ini diperkirakan cukup sampai pemasukan berikutnya.
  ///
  /// In id, this message translates to:
  /// **'Pola belanja saat ini diperkirakan cukup sampai pemasukan berikutnya.'**
  String get message420;

  /// Indonesian UI source: Pola belanjamu diperkirakan membuat dana cepat habis.
  ///
  /// In id, this message translates to:
  /// **'Pola belanjamu diperkirakan membuat dana cepat habis.'**
  String get message421;

  /// Indonesian UI source: Pratinjau
  ///
  /// In id, this message translates to:
  /// **'Pratinjau'**
  String get message422;

  /// Indonesian UI source: Preferensi belum menjadwalkan notifikasi perangkat.
  ///
  /// In id, this message translates to:
  /// **'Preferensi belum menjadwalkan notifikasi perangkat.'**
  String get message423;

  /// Indonesian UI source: Preferensi tersimpan pada preview ini. Notifikasi belum dijadwalkan.
  ///
  /// In id, this message translates to:
  /// **'Preferensi tersimpan pada preview ini. Notifikasi belum dijadwalkan.'**
  String get message424;

  /// Indonesian UI source: Privasi dan keamanan
  ///
  /// In id, this message translates to:
  /// **'Privasi dan keamanan'**
  String get message425;

  /// Indonesian UI source: Profil
  ///
  /// In id, this message translates to:
  /// **'Profil'**
  String get message426;

  /// Indonesian UI source: Profil Saya
  ///
  /// In id, this message translates to:
  /// **'Profil Saya'**
  String get message427;

  /// Indonesian UI source: Profil dan preferensi bersifat pribadi.
  ///
  /// In id, this message translates to:
  /// **'Profil dan preferensi bersifat pribadi.'**
  String get message428;

  /// Indonesian UI source: Proyeksi saldo
  ///
  /// In id, this message translates to:
  /// **'Proyeksi saldo'**
  String get message429;

  /// Indonesian UI source: Proyeksi saldo akhir
  ///
  /// In id, this message translates to:
  /// **'Proyeksi saldo akhir'**
  String get message430;

  /// Indonesian UI source: Proyeksi saldo setelah belanja
  ///
  /// In id, this message translates to:
  /// **'Proyeksi saldo setelah belanja'**
  String get message431;

  /// Indonesian UI source: Radius pencarian saat ini ditetapkan layanan: 2 km. Jarak tiap tempat belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Radius pencarian saat ini ditetapkan layanan: 2 km. Jarak tiap tempat belum tersedia.'**
  String get message432;

  /// Indonesian UI source: Rata-rata pengeluaran harian
  ///
  /// In id, this message translates to:
  /// **'Rata-rata pengeluaran harian'**
  String get message433;

  /// Indonesian UI source: Rekomendasi Makan
  ///
  /// In id, this message translates to:
  /// **'Rekomendasi Makan'**
  String get message434;

  /// Indonesian UI source: Rencana
  ///
  /// In id, this message translates to:
  /// **'Rencana'**
  String get message435;

  /// Indonesian UI source: Rencana & Pengingat
  ///
  /// In id, this message translates to:
  /// **'Rencana & Pengingat'**
  String get message436;

  /// Indonesian UI source: Rencana belanja per hari
  ///
  /// In id, this message translates to:
  /// **'Rencana belanja per hari'**
  String get message437;

  /// Indonesian UI source: Rencanakan kebutuhan
  ///
  /// In id, this message translates to:
  /// **'Rencanakan kebutuhan'**
  String get message438;

  /// Indonesian UI source: Rencanakan uang, ingat kewajiban, dan jalani hari dengan lebih tenang.
  ///
  /// In id, this message translates to:
  /// **'Rencanakan uang, ingat kewajiban, dan jalani hari dengan lebih tenang.'**
  String get message439;

  /// Indonesian UI source: Respons sesi tidak valid. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Respons sesi tidak valid. Coba lagi.'**
  String get message440;

  /// Indonesian UI source: Respons simulasi tidak lengkap. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Respons simulasi tidak lengkap. Coba lagi.'**
  String get message441;

  /// Indonesian UI source: Rincian Hari Ini
  ///
  /// In id, this message translates to:
  /// **'Rincian Hari Ini'**
  String get message442;

  /// Indonesian UI source: Rincian aktivitas yang telah dicatat.
  ///
  /// In id, this message translates to:
  /// **'Rincian aktivitas yang telah dicatat.'**
  String get message443;

  /// Indonesian UI source: Rincian harian belum tersedia dari server.
  ///
  /// In id, this message translates to:
  /// **'Rincian harian belum tersedia dari server.'**
  String get message444;

  /// Indonesian UI source: Rincian keuangan
  ///
  /// In id, this message translates to:
  /// **'Rincian keuangan'**
  String get message445;

  /// Indonesian UI source: Rincian periode
  ///
  /// In id, this message translates to:
  /// **'Rincian periode'**
  String get message446;

  /// Indonesian UI source: Ringkasan Keuanganmu
  ///
  /// In id, this message translates to:
  /// **'Ringkasan Keuanganmu'**
  String get message447;

  /// Indonesian UI source: Ringkasan demo gagal dimuat.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan demo gagal dimuat.'**
  String get message448;

  /// Indonesian UI source: Ringkasan gagal dimuat. Periksa koneksi ke backend.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan gagal dimuat. Periksa koneksi ke backend.'**
  String get message449;

  /// Indonesian UI source: Ringkasan keuangan
  ///
  /// In id, this message translates to:
  /// **'Ringkasan keuangan'**
  String get message450;

  /// Indonesian UI source: Riwayat Transaksi
  ///
  /// In id, this message translates to:
  /// **'Riwayat Transaksi'**
  String get message451;

  /// Indonesian UI source: Riwayat transaksi bersifat pribadi.
  ///
  /// In id, this message translates to:
  /// **'Riwayat transaksi bersifat pribadi.'**
  String get message452;

  /// Indonesian UI source: Runway Saat Ini
  ///
  /// In id, this message translates to:
  /// **'Runway Saat Ini'**
  String get message453;

  /// Indonesian UI source: Runway Simulasi
  ///
  /// In id, this message translates to:
  /// **'Runway Simulasi'**
  String get message454;

  /// Indonesian UI source: Runway berkurang {p0} dari kondisi saat ini.
  ///
  /// In id, this message translates to:
  /// **'Runway berkurang {p0} dari kondisi saat ini.'**
  String message455(String p0);

  /// Indonesian UI source: Runway simulasi: {p0} hari. {p1}
  ///
  /// In id, this message translates to:
  /// **'Runway simulasi: {count0, plural, other{{p0}}} hari. {p1}'**
  String message456(String p0, String p1, num count0);

  /// Indonesian UI source: Saldo Aktual
  ///
  /// In id, this message translates to:
  /// **'Saldo Aktual'**
  String get message457;

  /// Indonesian UI source: Saldo Awal
  ///
  /// In id, this message translates to:
  /// **'Saldo Awal'**
  String get message458;

  /// Indonesian UI source: Saldo awal
  ///
  /// In id, this message translates to:
  /// **'Saldo awal'**
  String get message459;

  /// Indonesian UI source: Saldo dan pemasukan
  ///
  /// In id, this message translates to:
  /// **'Saldo dan pemasukan'**
  String get message460;

  /// Indonesian UI source: Satu Saldo Gabungan
  ///
  /// In id, this message translates to:
  /// **'Satu Saldo Gabungan'**
  String get message461;

  /// Indonesian UI source: Saya Punya Tautan Pemulihan
  ///
  /// In id, this message translates to:
  /// **'Saya Punya Tautan Pemulihan'**
  String get message462;

  /// Indonesian UI source: Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.
  ///
  /// In id, this message translates to:
  /// **'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi.'**
  String get message463;

  /// Indonesian UI source: Sebelumnya
  ///
  /// In id, this message translates to:
  /// **'Sebelumnya'**
  String get message464;

  /// Indonesian UI source: Sedang buka
  ///
  /// In id, this message translates to:
  /// **'Sedang buka'**
  String get message465;

  /// Indonesian UI source: Sedang menyiapkan jawaban...
  ///
  /// In id, this message translates to:
  /// **'Sedang menyiapkan jawaban...'**
  String get message466;

  /// Indonesian UI source: Sedang tutup
  ///
  /// In id, this message translates to:
  /// **'Sedang tutup'**
  String get message467;

  /// Indonesian UI source: Segera hadir
  ///
  /// In id, this message translates to:
  /// **'Segera hadir'**
  String get message468;

  /// Indonesian UI source: Sekali Bayar
  ///
  /// In id, this message translates to:
  /// **'Sekali Bayar'**
  String get message469;

  /// Indonesian UI source: Selamat Datang Kembali
  ///
  /// In id, this message translates to:
  /// **'Selamat Datang Kembali'**
  String get message470;

  /// Indonesian UI source: Selamat datang kembali
  ///
  /// In id, this message translates to:
  /// **'Selamat datang kembali'**
  String get message471;

  /// Indonesian UI source: Selesai
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get message472;

  /// Indonesian UI source: Selesaikan
  ///
  /// In id, this message translates to:
  /// **'Selesaikan'**
  String get message473;

  /// Indonesian UI source: Selisih
  ///
  /// In id, this message translates to:
  /// **'Selisih'**
  String get message474;

  /// Indonesian UI source: Sembunyikan kata sandi
  ///
  /// In id, this message translates to:
  /// **'Sembunyikan kata sandi'**
  String get message475;

  /// Indonesian UI source: Semua
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get message476;

  /// Indonesian UI source: Semua kategori
  ///
  /// In id, this message translates to:
  /// **'Semua kategori'**
  String get message477;

  /// Indonesian UI source: Sertakan minimal 1 huruf kapital (A–Z).
  ///
  /// In id, this message translates to:
  /// **'Sertakan minimal 1 huruf kapital (A–Z).'**
  String get message478;

  /// Indonesian UI source: Sertakan minimal 1 simbol, misalnya !, @, #, atau %.
  ///
  /// In id, this message translates to:
  /// **'Sertakan minimal 1 simbol, misalnya !, @, #, atau %.'**
  String get message479;

  /// Indonesian UI source: Sesi belum dapat disimpan dengan aman. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Sesi belum dapat disimpan dengan aman. Coba lagi.'**
  String get message480;

  /// Indonesian UI source: Sesi berakhir. Masuk kembali untuk melanjutkan.
  ///
  /// In id, this message translates to:
  /// **'Sesi berakhir. Masuk kembali untuk melanjutkan.'**
  String get message481;

  /// Indonesian UI source: Sesi lokal sudah dihapus. Pencabutan sesi server belum dapat dikonfirmasi.
  ///
  /// In id, this message translates to:
  /// **'Sesi lokal sudah dihapus. Pencabutan sesi server belum dapat dikonfirmasi.'**
  String get message482;

  /// Indonesian UI source: Sesuaikan Dengan Kondisimu
  ///
  /// In id, this message translates to:
  /// **'Sesuaikan Dengan Kondisimu'**
  String get message483;

  /// Indonesian UI source: Sesuaikan pencarian dengan sisa uangmu.
  ///
  /// In id, this message translates to:
  /// **'Sesuaikan pencarian dengan sisa uangmu.'**
  String get message484;

  /// Indonesian UI source: Sesuaikan pengalaman aplikasi.
  ///
  /// In id, this message translates to:
  /// **'Sesuaikan pengalaman aplikasi.'**
  String get message485;

  /// Indonesian UI source: Setiap Bulan
  ///
  /// In id, this message translates to:
  /// **'Setiap Bulan'**
  String get message486;

  /// Indonesian UI source: Setiap Minggu
  ///
  /// In id, this message translates to:
  /// **'Setiap Minggu'**
  String get message487;

  /// Indonesian UI source: Setiap bulan
  ///
  /// In id, this message translates to:
  /// **'Setiap bulan'**
  String get message488;

  /// Indonesian UI source: Setiap minggu
  ///
  /// In id, this message translates to:
  /// **'Setiap minggu'**
  String get message489;

  /// Indonesian UI source: Siapkan Keuanganmu
  ///
  /// In id, this message translates to:
  /// **'Siapkan Keuanganmu'**
  String get message490;

  /// Indonesian UI source: Siapkan keuanganmu dulu
  ///
  /// In id, this message translates to:
  /// **'Siapkan keuanganmu dulu'**
  String get message491;

  /// Indonesian UI source: Silakan coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Silakan coba lagi.'**
  String get message492;

  /// Indonesian UI source: Simpan
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get message493;

  /// Indonesian UI source: Simpan & Mulai
  ///
  /// In id, this message translates to:
  /// **'Simpan & Mulai'**
  String get message494;

  /// Indonesian UI source: Simpan Kata Sandi
  ///
  /// In id, this message translates to:
  /// **'Simpan Kata Sandi'**
  String get message495;

  /// Indonesian UI source: Simpan Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Simpan Kewajiban'**
  String get message496;

  /// Indonesian UI source: Simpan Perubahan
  ///
  /// In id, this message translates to:
  /// **'Simpan Perubahan'**
  String get message497;

  /// Indonesian UI source: Simpan Preferensi
  ///
  /// In id, this message translates to:
  /// **'Simpan Preferensi'**
  String get message498;

  /// Indonesian UI source: Simpan kata sandi baru
  ///
  /// In id, this message translates to:
  /// **'Simpan kata sandi baru'**
  String get message499;

  /// Indonesian UI source: Simpan pengaturan
  ///
  /// In id, this message translates to:
  /// **'Simpan pengaturan'**
  String get message500;

  /// Indonesian UI source: Simulasi
  ///
  /// In id, this message translates to:
  /// **'Simulasi'**
  String get message501;

  /// Indonesian UI source: Simulasi Hemat
  ///
  /// In id, this message translates to:
  /// **'Simulasi Hemat'**
  String get message502;

  /// Indonesian UI source: Simulasi tidak menyimpan transaksi.
  ///
  /// In id, this message translates to:
  /// **'Simulasi tidak menyimpan transaksi.'**
  String get message503;

  /// Indonesian UI source: Sisa Aman Hari Ini
  ///
  /// In id, this message translates to:
  /// **'Sisa Aman Hari Ini'**
  String get message504;

  /// Indonesian UI source: Sisa dana gabungan
  ///
  /// In id, this message translates to:
  /// **'Sisa dana gabungan'**
  String get message505;

  /// Indonesian UI source: Sisa hari ini: {p0}
  ///
  /// In id, this message translates to:
  /// **'Sisa hari ini: {p0}'**
  String message506(String p0);

  /// Indonesian UI source: Sisa harian
  ///
  /// In id, this message translates to:
  /// **'Sisa harian'**
  String get message507;

  /// Indonesian UI source: Sisa waktu hingga pemasukan
  ///
  /// In id, this message translates to:
  /// **'Sisa waktu hingga pemasukan'**
  String get message508;

  /// Indonesian UI source: Sisihkan kebutuhan yang wajib dibayar terlebih dahulu.
  ///
  /// In id, this message translates to:
  /// **'Sisihkan kebutuhan yang wajib dibayar terlebih dahulu.'**
  String get message509;

  /// Indonesian UI source: Status keuangan
  ///
  /// In id, this message translates to:
  /// **'Status keuangan'**
  String get message510;

  /// Indonesian UI source: Status {p0}
  ///
  /// In id, this message translates to:
  /// **'Status {p0}'**
  String message511(String p0);

  /// Indonesian UI source: Sudah membayar tagihan?
  ///
  /// In id, this message translates to:
  /// **'Sudah membayar tagihan?'**
  String get message512;

  /// Indonesian UI source: Sudah punya akun?
  ///
  /// In id, this message translates to:
  /// **'Sudah punya akun?'**
  String get message513;

  /// Indonesian UI source: Sudah punya akun? Masuk
  ///
  /// In id, this message translates to:
  /// **'Sudah punya akun? Masuk'**
  String get message514;

  /// Indonesian UI source: Sudah terverifikasi? Masuk
  ///
  /// In id, this message translates to:
  /// **'Sudah terverifikasi? Masuk'**
  String get message515;

  /// Indonesian UI source: Sumber Pemasukan
  ///
  /// In id, this message translates to:
  /// **'Sumber Pemasukan'**
  String get message516;

  /// Indonesian UI source: Sumber: Google Maps
  ///
  /// In id, this message translates to:
  /// **'Sumber: Google Maps'**
  String get message517;

  /// Indonesian UI source: Sumber: {p0}
  ///
  /// In id, this message translates to:
  /// **'Sumber: {p0}'**
  String message518(String p0);

  /// Indonesian UI source: Tagihan Aktif
  ///
  /// In id, this message translates to:
  /// **'Tagihan Aktif'**
  String get message519;

  /// Indonesian UI source: Tagihan dan dana cadangan
  ///
  /// In id, this message translates to:
  /// **'Tagihan dan dana cadangan'**
  String get message520;

  /// Indonesian UI source: Tagihan dan pengingat bersifat pribadi.
  ///
  /// In id, this message translates to:
  /// **'Tagihan dan pengingat bersifat pribadi.'**
  String get message521;

  /// Indonesian UI source: Tagihan mendekati jatuh tempo
  ///
  /// In id, this message translates to:
  /// **'Tagihan mendekati jatuh tempo'**
  String get message522;

  /// Indonesian UI source: Tagihan {p0} akan dihapus. Dana tersedia akan diperbarui.
  ///
  /// In id, this message translates to:
  /// **'Tagihan {p0} akan dihapus. Dana tersedia akan diperbarui.'**
  String message523(String p0);

  /// Indonesian UI source: Tagihan {p0} akan dihapus. Transaksi pelunasannya tetap ada di riwayat.
  ///
  /// In id, this message translates to:
  /// **'Tagihan {p0} akan dihapus. Transaksi pelunasannya tetap ada di riwayat.'**
  String message524(String p0);

  /// Indonesian UI source: Tambah Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Tambah Kewajiban'**
  String get message525;

  /// Indonesian UI source: Tambah Pengingat
  ///
  /// In id, this message translates to:
  /// **'Tambah Pengingat'**
  String get message526;

  /// Indonesian UI source: Tambah Tagihan
  ///
  /// In id, this message translates to:
  /// **'Tambah Tagihan'**
  String get message527;

  /// Indonesian UI source: Tambah kewajiban
  ///
  /// In id, this message translates to:
  /// **'Tambah kewajiban'**
  String get message528;

  /// Indonesian UI source: Tambah riwayat pengeluaran agar sistem bisa mengestimasi rata-rata belanjamu.
  ///
  /// In id, this message translates to:
  /// **'Tambah riwayat pengeluaran agar sistem bisa mengestimasi rata-rata belanjamu.'**
  String get message529;

  /// Indonesian UI source: Tampilan
  ///
  /// In id, this message translates to:
  /// **'Tampilan'**
  String get message530;

  /// Indonesian UI source: Tampilkan kata sandi
  ///
  /// In id, this message translates to:
  /// **'Tampilkan kata sandi'**
  String get message531;

  /// Indonesian UI source: Tandai Lunas
  ///
  /// In id, this message translates to:
  /// **'Tandai Lunas'**
  String get message532;

  /// Indonesian UI source: Tandai Selesai
  ///
  /// In id, this message translates to:
  /// **'Tandai Selesai'**
  String get message533;

  /// Indonesian UI source: Tanggal
  ///
  /// In id, this message translates to:
  /// **'Tanggal'**
  String get message534;

  /// Indonesian UI source: Tanggal akun belum dapat dimuat.
  ///
  /// In id, this message translates to:
  /// **'Tanggal akun belum dapat dimuat.'**
  String get message535;

  /// Indonesian UI source: Tanggal harus setelah hari ini.
  ///
  /// In id, this message translates to:
  /// **'Tanggal harus setelah hari ini.'**
  String get message536;

  /// Indonesian UI source: Tanggal pemasukan berikutnya
  ///
  /// In id, this message translates to:
  /// **'Tanggal pemasukan berikutnya'**
  String get message537;

  /// Indonesian UI source: Tanggal pemasukan berikutnya (opsional)
  ///
  /// In id, this message translates to:
  /// **'Tanggal pemasukan berikutnya (opsional)'**
  String get message538;

  /// Indonesian UI source: Tanggal pengingat
  ///
  /// In id, this message translates to:
  /// **'Tanggal pengingat'**
  String get message539;

  /// Indonesian UI source: Tanggal tidak boleh di masa depan.
  ///
  /// In id, this message translates to:
  /// **'Tanggal tidak boleh di masa depan.'**
  String get message540;

  /// Indonesian UI source: Tanggal transaksi
  ///
  /// In id, this message translates to:
  /// **'Tanggal transaksi'**
  String get message541;

  /// Indonesian UI source: Tanya AI
  ///
  /// In id, this message translates to:
  /// **'Tanya AI'**
  String get message542;

  /// Indonesian UI source: Tanya AI Rantau tentang kondisi uangmu.
  ///
  /// In id, this message translates to:
  /// **'Tanya AI Rantau tentang kondisi uangmu.'**
  String get message543;

  /// Indonesian UI source: Tanya kondisi uangmu atau cari cara mengatur pengeluaran dengan lebih tenang.
  ///
  /// In id, this message translates to:
  /// **'Tanya kondisi uangmu atau cari cara mengatur pengeluaran dengan lebih tenang.'**
  String get message544;

  /// Indonesian UI source: Tanyakan sesuatu...
  ///
  /// In id, this message translates to:
  /// **'Tanyakan sesuatu...'**
  String get message545;

  /// Indonesian UI source: Tanyakan tentang uang dan kebutuhanmu.
  ///
  /// In id, this message translates to:
  /// **'Tanyakan tentang uang dan kebutuhanmu.'**
  String get message546;

  /// Indonesian UI source: Tautan atau token pemulihan
  ///
  /// In id, this message translates to:
  /// **'Tautan atau token pemulihan'**
  String get message547;

  /// Indonesian UI source: Tautan atau token verifikasi
  ///
  /// In id, this message translates to:
  /// **'Tautan atau token verifikasi'**
  String get message548;

  /// Indonesian UI source: Tautan belum dapat dibuka. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Tautan belum dapat dibuka. Coba lagi.'**
  String get message549;

  /// Indonesian UI source: Tautan tempat belum tersedia.
  ///
  /// In id, this message translates to:
  /// **'Tautan tempat belum tersedia.'**
  String get message550;

  /// Indonesian UI source: Telah digunakan: {p0}
  ///
  /// In id, this message translates to:
  /// **'Telah digunakan: {p0}'**
  String message551(String p0);

  /// Indonesian UI source: Teman Perjalanan / Finansialmu.
  ///
  /// In id, this message translates to:
  /// **'Teman Perjalanan\nFinansialmu.'**
  String get message552;

  /// Indonesian UI source: Tempel tautan dari email
  ///
  /// In id, this message translates to:
  /// **'Tempel tautan dari email'**
  String get message553;

  /// Indonesian UI source: Tempel tautan dari email, lalu buat kata sandi baru.
  ///
  /// In id, this message translates to:
  /// **'Tempel tautan dari email, lalu buat kata sandi baru.'**
  String get message554;

  /// Indonesian UI source: Tepat waktu
  ///
  /// In id, this message translates to:
  /// **'Tepat waktu'**
  String get message555;

  /// Indonesian UI source: Terang (Light Mode)
  ///
  /// In id, this message translates to:
  /// **'Terang (Light Mode)'**
  String get message556;

  /// Indonesian UI source: Terlewat {p0} hari
  ///
  /// In id, this message translates to:
  /// **'Terlewat {count0, plural, other{{p0}}} hari'**
  String message557(String p0, num count0);

  /// Indonesian UI source: Termasuk transaksi pelunasan tagihan; berbeda dari perhitungan belanja harian.
  ///
  /// In id, this message translates to:
  /// **'Termasuk transaksi pelunasan tagihan; berbeda dari perhitungan belanja harian.'**
  String get message558;

  /// Indonesian UI source: Terpakai hari ini
  ///
  /// In id, this message translates to:
  /// **'Terpakai hari ini'**
  String get message559;

  /// Indonesian UI source: Tidak ada catatan
  ///
  /// In id, this message translates to:
  /// **'Tidak ada catatan'**
  String get message560;

  /// Indonesian UI source: Tidak ada tagihan pada filter ini
  ///
  /// In id, this message translates to:
  /// **'Tidak ada tagihan pada filter ini'**
  String get message561;

  /// Indonesian UI source: Tidak dapat terhubung. Periksa koneksi lalu coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Tidak dapat terhubung. Periksa koneksi lalu coba lagi.'**
  String get message562;

  /// Indonesian UI source: Tinggalkan
  ///
  /// In id, this message translates to:
  /// **'Tinggalkan'**
  String get message563;

  /// Indonesian UI source: Tinggalkan isian?
  ///
  /// In id, this message translates to:
  /// **'Tinggalkan isian?'**
  String get message564;

  /// Indonesian UI source: Tulis pertanyaan
  ///
  /// In id, this message translates to:
  /// **'Tulis pertanyaan'**
  String get message565;

  /// Indonesian UI source: Tulis pertanyaan terlebih dahulu.
  ///
  /// In id, this message translates to:
  /// **'Tulis pertanyaan terlebih dahulu.'**
  String get message566;

  /// Indonesian UI source: Tutup
  ///
  /// In id, this message translates to:
  /// **'Tutup'**
  String get message567;

  /// Indonesian UI source: Tutup chat
  ///
  /// In id, this message translates to:
  /// **'Tutup chat'**
  String get message568;

  /// Indonesian UI source: Transaksi
  ///
  /// In id, this message translates to:
  /// **'Transaksi'**
  String get message569;

  /// Indonesian UI source: Transaksi Tersimpan
  ///
  /// In id, this message translates to:
  /// **'Transaksi Tersimpan'**
  String get message570;

  /// Indonesian UI source: Transaksi pelunasan tagihan hanya dapat diubah catatannya.
  ///
  /// In id, this message translates to:
  /// **'Transaksi pelunasan tagihan hanya dapat diubah catatannya.'**
  String get message571;

  /// Indonesian UI source: Transaksi tidak ditemukan
  ///
  /// In id, this message translates to:
  /// **'Transaksi tidak ditemukan'**
  String get message572;

  /// Indonesian UI source: Transaksi {p0} sebesar {p1} akan dihapus. Dana tersedia ikut dihitung ulang.
  ///
  /// In id, this message translates to:
  /// **'Transaksi {p0} sebesar {p1} akan dihapus. Dana tersedia ikut dihitung ulang.'**
  String message573(String p0, String p1);

  /// Indonesian UI source: Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.
  ///
  /// In id, this message translates to:
  /// **'Uang yang bisa digunakan setelah menyisihkan kewajiban dan cadangan.'**
  String get message574;

  /// Indonesian UI source: Ubah Alokasi
  ///
  /// In id, this message translates to:
  /// **'Ubah Alokasi'**
  String get message575;

  /// Indonesian UI source: Ubah Kewajiban
  ///
  /// In id, this message translates to:
  /// **'Ubah Kewajiban'**
  String get message576;

  /// Indonesian UI source: Ubah foto profil
  ///
  /// In id, this message translates to:
  /// **'Ubah foto profil'**
  String get message577;

  /// Indonesian UI source: Ulangi kata sandi
  ///
  /// In id, this message translates to:
  /// **'Ulangi kata sandi'**
  String get message578;

  /// Indonesian UI source: Unggah foto belum tersedia dari server.
  ///
  /// In id, this message translates to:
  /// **'Unggah foto belum tersedia dari server.'**
  String get message579;

  /// Indonesian UI source: Verifikasi & Masuk
  ///
  /// In id, this message translates to:
  /// **'Verifikasi & Masuk'**
  String get message580;

  /// Indonesian UI source: Waktu
  ///
  /// In id, this message translates to:
  /// **'Waktu'**
  String get message581;

  /// Indonesian UI source: Waktu pengingat sudah lewat. Pilih jeda yang lebih singkat.
  ///
  /// In id, this message translates to:
  /// **'Waktu pengingat sudah lewat. Pilih jeda yang lebih singkat.'**
  String get message582;

  /// Indonesian UI source: Waspada
  ///
  /// In id, this message translates to:
  /// **'Waspada'**
  String get message583;

  /// Indonesian UI source: Ya, Buang
  ///
  /// In id, this message translates to:
  /// **'Ya, Buang'**
  String get message584;

  /// Indonesian UI source: Ya, Hapus
  ///
  /// In id, this message translates to:
  /// **'Ya, Hapus'**
  String get message585;

  /// Indonesian UI source: Ya, Keluar
  ///
  /// In id, this message translates to:
  /// **'Ya, Keluar'**
  String get message586;

  /// Indonesian UI source: Ya, Sudah Lunas
  ///
  /// In id, this message translates to:
  /// **'Ya, Sudah Lunas'**
  String get message587;

  /// Indonesian UI source: Yakin Untuk Keluar Dari Akun?
  ///
  /// In id, this message translates to:
  /// **'Yakin Untuk Keluar Dari Akun?'**
  String get message588;

  /// Indonesian UI source: Yuk, lihat kondisi keuanganmu hari ini.
  ///
  /// In id, this message translates to:
  /// **'Yuk, lihat kondisi keuanganmu hari ini.'**
  String get message589;

  /// Indonesian UI source: Token baru dikirim.
  ///
  /// In id, this message translates to:
  /// **'Token baru dikirim.'**
  String get message590;

  /// Indonesian UI source: Token reset
  ///
  /// In id, this message translates to:
  /// **'Token reset'**
  String get message591;

  /// Indonesian UI source: hari
  ///
  /// In id, this message translates to:
  /// **'hari'**
  String get message592;

  /// Indonesian UI source: bulan
  ///
  /// In id, this message translates to:
  /// **'bulan'**
  String get message593;

  /// Indonesian UI source: {p0} hari
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari'**
  String message594(String p0, num count0);

  /// Indonesian UI source: {p0} hari lagi
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari lagi'**
  String message595(String p0, num count0);

  /// Indonesian UI source: {p0} hari tersisa
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari tersisa'**
  String message596(String p0, num count0);

  /// Indonesian UI source: {p0} detik
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} detik'**
  String message597(String p0, num count0);

  /// Indonesian UI source: {p0} menit sebelumnya
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} menit sebelumnya'**
  String message598(String p0, num count0);

  /// Indonesian UI source: {p0}/hari
  ///
  /// In id, this message translates to:
  /// **'{p0}/hari'**
  String message599(String p0);

  /// Indonesian UI source: {p0} ÷ {p1} per hari
  ///
  /// In id, this message translates to:
  /// **'{p0} ÷ {p1} per hari'**
  String message600(String p0, String p1);

  /// Indonesian UI source: {p0} telah digunakan dari {p1}
  ///
  /// In id, this message translates to:
  /// **'{p0} telah digunakan dari {p1}'**
  String message601(String p0, String p1);

  /// Indonesian UI source: {p0} hari, mulai {p1}
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari, mulai {p1}'**
  String message602(String p0, String p1, num count0);

  /// Indonesian UI source: Tips AI Companion
  ///
  /// In id, this message translates to:
  /// **'Tips AI Companion'**
  String get message603;

  /// Indonesian UI source: {p0} akan dikeluarkan dari rencana ini.
  ///
  /// In id, this message translates to:
  /// **'{p0} akan dikeluarkan dari rencana ini.'**
  String message604(String p0);

  /// Indonesian UI source: {p0} hari hingga pemasukan berikutnya.
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari hingga pemasukan berikutnya.'**
  String message605(String p0, num count0);

  /// Indonesian UI source: {p0} hari sampai pemasukan
  ///
  /// In id, this message translates to:
  /// **'{count0, plural, other{{p0}}} hari sampai pemasukan'**
  String message606(String p0, num count0);

  /// Indonesian UI source: {p0} {p1} akan menjadi pengeluaran dan tidak lagi mengurangi dana tersedia sebagai kewajiban tertunda.
  ///
  /// In id, this message translates to:
  /// **'{p0} {p1} akan menjadi pengeluaran dan tidak lagi mengurangi dana tersedia sebagai kewajiban tertunda.'**
  String message607(String p0, String p1);

  /// Indonesian UI source: {p0} {p1} {p2} di riwayat. Ringkasan keuangan telah diperbarui oleh sistem.
  ///
  /// In id, this message translates to:
  /// **'{p0} {p1} {p2} di riwayat. Ringkasan keuangan telah diperbarui oleh sistem.'**
  String message608(String p0, String p1, String p2);

  /// Indonesian UI source: Bahasa mengikuti perangkat
  ///
  /// In id, this message translates to:
  /// **'Bahasa mengikuti perangkat'**
  String get message609;

  /// Indonesian UI source: Bahasa tersimpan di perangkat ini.
  ///
  /// In id, this message translates to:
  /// **'Bahasa tersimpan di perangkat ini.'**
  String get message610;

  /// Indonesian UI source: Bahasa berubah, tetapi belum dapat disimpan. Coba lagi.
  ///
  /// In id, this message translates to:
  /// **'Bahasa berubah, tetapi belum dapat disimpan. Coba lagi.'**
  String get message611;

  /// Indonesian UI source: Mengikuti perangkat
  ///
  /// In id, this message translates to:
  /// **'Mengikuti perangkat'**
  String get message612;

  /// Indonesian UI source: Email atau kata sandi tidak sesuai.
  ///
  /// In id, this message translates to:
  /// **'Email atau kata sandi tidak sesuai.'**
  String get message613;

  /// Indonesian UI source: Terlalu banyak permintaan. Coba lagi nanti.
  ///
  /// In id, this message translates to:
  /// **'Terlalu banyak permintaan. Coba lagi nanti.'**
  String get message614;

  /// Indonesian UI source: Tautan atau token sudah tidak valid.
  ///
  /// In id, this message translates to:
  /// **'Tautan atau token sudah tidak valid.'**
  String get message615;

  /// Indonesian UI source: Layanan AI sedang tidak tersedia.
  ///
  /// In id, this message translates to:
  /// **'Layanan AI sedang tidak tersedia.'**
  String get message616;

  /// Transaction success verb
  ///
  /// In id, this message translates to:
  /// **'ditambahkan'**
  String get message617;

  /// Transaction success verb
  ///
  /// In id, this message translates to:
  /// **'diperbarui'**
  String get message618;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Makanan & Minuman'**
  String get message619;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Transportasi'**
  String get message620;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Belanja Kebutuhan'**
  String get message621;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Kos & Tempat Tinggal'**
  String get message622;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Internet & Pulsa'**
  String get message623;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Pendidikan'**
  String get message624;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Hiburan'**
  String get message625;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Tagihan'**
  String get message626;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Kiriman Orang Tua'**
  String get message627;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Beasiswa'**
  String get message628;

  /// Built-in category label, only when is_default is true.
  ///
  /// In id, this message translates to:
  /// **'Gaji/Part-time'**
  String get message629;

  /// Email input example, not user data
  ///
  /// In id, this message translates to:
  /// **'nama@email.com'**
  String get message630;

  /// No description provided for @profileTimezoneLabel.
  ///
  /// In id, this message translates to:
  /// **'Zona waktu akun'**
  String get profileTimezoneLabel;

  /// No description provided for @profileTimezoneInvalid.
  ///
  /// In id, this message translates to:
  /// **'Gunakan nama zona waktu seperti Asia/Jakarta atau UTC.'**
  String get profileTimezoneInvalid;

  /// No description provided for @profileTimezoneNotice.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Asia/Jakarta, Asia/Makassar, Asia/Jayapura, atau UTC. Perubahan zona waktu memuat ulang tanggal dan ringkasan; histori tidak diubah.'**
  String get profileTimezoneNotice;

  /// No description provided for @profilePhoneUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Nomor WhatsApp belum dapat disimpan.'**
  String get profilePhoneUnavailable;

  /// No description provided for @profileInvalidInput.
  ///
  /// In id, this message translates to:
  /// **'Periksa nama, kota, dan zona waktu profil.'**
  String get profileInvalidInput;

  /// No description provided for @companionTodayLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas hari ini'**
  String get companionTodayLimit;

  /// No description provided for @companionRemainingToday.
  ///
  /// In id, this message translates to:
  /// **'Sisa hari ini'**
  String get companionRemainingToday;

  /// No description provided for @foodNearbyQuotaNote.
  ///
  /// In id, this message translates to:
  /// **'Pencarian lokasi tidak memakai kuota chat. Hasil tanpa harga ditandai; sesuaikan harga langsung di tempat.'**
  String get foodNearbyQuotaNote;

  /// No description provided for @foodPriceNotice.
  ///
  /// In id, this message translates to:
  /// **'Kisaran harga tempat, bukan harga menu. Cek menu untuk memastikan.'**
  String get foodPriceNotice;

  /// No description provided for @reminderChannelDescription.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi untuk pengingat yang kamu buat di Rencana.'**
  String get reminderChannelDescription;

  /// No description provided for @billGroupOverdue.
  ///
  /// In id, this message translates to:
  /// **'Terlambat'**
  String get billGroupOverdue;

  /// No description provided for @billGroupSoon.
  ///
  /// In id, this message translates to:
  /// **'7 hari ke depan'**
  String get billGroupSoon;

  /// No description provided for @billGroupLater.
  ///
  /// In id, this message translates to:
  /// **'Nanti'**
  String get billGroupLater;

  /// No description provided for @billPaidSection.
  ///
  /// In id, this message translates to:
  /// **'Sudah lunas ({p0})'**
  String billPaidSection(String p0);

  /// No description provided for @billPaidOn.
  ///
  /// In id, this message translates to:
  /// **'Dibayar {p0}'**
  String billPaidOn(String p0);

  /// No description provided for @billAllPaid.
  ///
  /// In id, this message translates to:
  /// **'Semua tagihan sudah lunas'**
  String get billAllPaid;

  /// No description provided for @billPayEarlyTitle.
  ///
  /// In id, this message translates to:
  /// **'Bayar lebih awal?'**
  String get billPayEarlyTitle;

  /// No description provided for @billNotDueYet.
  ///
  /// In id, this message translates to:
  /// **'Tagihan ini baru jatuh tempo {p0}.'**
  String billNotDueYet(String p0);

  /// No description provided for @billNextCreated.
  ///
  /// In id, this message translates to:
  /// **'Tagihan berikutnya jatuh tempo {p0} akan dibuat otomatis.'**
  String billNextCreated(String p0);

  /// No description provided for @billNextLabel.
  ///
  /// In id, this message translates to:
  /// **'Tagihan berikutnya'**
  String get billNextLabel;

  /// No description provided for @authCodeVerifyLabel.
  ///
  /// In id, this message translates to:
  /// **'Kode verifikasi'**
  String get authCodeVerifyLabel;

  /// No description provided for @authCodeResetLabel.
  ///
  /// In id, this message translates to:
  /// **'Kode pemulihan'**
  String get authCodeResetLabel;

  /// No description provided for @authCodeHint.
  ///
  /// In id, this message translates to:
  /// **'6 digit dari email'**
  String get authCodeHint;

  /// No description provided for @authCodeInvalid.
  ///
  /// In id, this message translates to:
  /// **'Masukkan 6 digit kode dari email.'**
  String get authCodeInvalid;

  /// Shown for the INVALID_TOKEN error code.
  ///
  /// In id, this message translates to:
  /// **'Kode tidak valid atau sudah berakhir.'**
  String get authCodeRejected;

  /// No description provided for @authCodeResend.
  ///
  /// In id, this message translates to:
  /// **'Kirim ulang kode'**
  String get authCodeResend;

  /// No description provided for @authCodeResent.
  ///
  /// In id, this message translates to:
  /// **'Kode baru telah dikirim.'**
  String get authCodeResent;

  /// No description provided for @authHaveResetCode.
  ///
  /// In id, this message translates to:
  /// **'Saya Punya Kode'**
  String get authHaveResetCode;

  /// No description provided for @authVerifyCodeIntro.
  ///
  /// In id, this message translates to:
  /// **'Kami mengirim kode 6 digit ke {p0}. Masukkan kode itu di bawah. Kode berlaku 15 menit.'**
  String authVerifyCodeIntro(String p0);

  /// No description provided for @authResetCodeIntro.
  ///
  /// In id, this message translates to:
  /// **'Masukkan kode 6 digit yang dikirim ke {p0}, lalu buat kata sandi baru.'**
  String authResetCodeIntro(String p0);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
