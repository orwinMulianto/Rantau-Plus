import '../../auth/data/auth_api.dart';

class AccountDetails {
  const AccountDetails({
    required this.name,
    required this.email,
    this.phone = '',
    this.city = '',
    this.timezone = 'Asia/Jakarta',
    this.avatarAsset,
  });
  final String name, email, phone, city, timezone;

  /// Asset hanya disediakan adapter preview; backend kelak memakai URL tervalidasi.
  final String? avatarAsset;
}

class AccountPreferences {
  const AccountPreferences({
    this.bills = false,
    this.daily = false,
    this.weekly = false,
    this.aiTips = false,
  });
  final bool bills, daily, weekly, aiTips;
}

abstract interface class AccountRepository {
  bool get editable;
  bool get phoneEditable;
  bool get avatarEditable;
  bool get preferencesEditable;
  Future<AccountDetails> load();
  Future<AccountDetails> save({
    String? name,
    String? phone,
    String? city,
    String? timezone,
  });
  Future<AccountDetails> setAvatar(bool useSample);
  Future<AccountPreferences> preferences();
  Future<void> savePreferences(AccountPreferences preferences);
}

/// Backend saat ini hanya menyediakan GET /auth/me, belum endpoint perubahan profil.
class ReadOnlyAccountRepository implements AccountRepository {
  const ReadOnlyAccountRepository(this.auth);
  final AuthApi auth;
  @override
  bool get editable => false;
  @override
  bool get phoneEditable => false;
  @override
  bool get avatarEditable => false;
  @override
  bool get preferencesEditable => false;
  @override
  Future<AccountDetails> load() async {
    final p = await auth.me();
    return AccountDetails(name: p.name, email: p.email);
  }

  @override
  Future<AccountDetails> save({
    String? name,
    String? phone,
    String? city,
    String? timezone,
  }) async => throw const AccountFeatureUnavailable();
  @override
  Future<AccountDetails> setAvatar(bool useSample) async =>
      throw const AccountFeatureUnavailable();
  @override
  Future<AccountPreferences> preferences() async =>
      throw const AccountFeatureUnavailable();
  @override
  Future<void> savePreferences(AccountPreferences preferences) async =>
      throw const AccountFeatureUnavailable();
}

class AccountFeatureUnavailable implements Exception {
  const AccountFeatureUnavailable();
  @override
  String toString() => 'Penyimpanan profil dan preferensi belum tersedia.';
}
