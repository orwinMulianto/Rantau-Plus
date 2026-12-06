import '../../auth/data/auth_api.dart';

class AccountDetails {
  const AccountDetails({
    required this.name,
    required this.email,
    this.phone = '',
    this.city = '',
    this.avatarAsset,
  });
  final String name, email, phone, city;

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
  Future<AccountDetails> load();
  Future<AccountDetails> save({
    required String name,
    required String phone,
    required String city,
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
  Future<AccountDetails> load() async {
    final p = await auth.me();
    return AccountDetails(name: p.name, email: p.email);
  }

  @override
  Future<AccountDetails> save({
    required String name,
    required String phone,
    required String city,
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
