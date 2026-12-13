import '../../../core/network/rantau_api.dart';
import 'account_repository.dart';

class HttpAccountRepository implements AccountRepository {
  const HttpAccountRepository(this.api);

  final RantauApi api;

  @override
  bool get editable => true;
  @override
  bool get phoneEditable => false;
  @override
  bool get avatarEditable => false;
  @override
  bool get preferencesEditable => false;

  @override
  Future<AccountDetails> load() async {
    final response = await api.request('GET', '/api/v1/auth/me', private: true);
    return _parse(RantauApi.data(response));
  }

  @override
  Future<AccountDetails> save({
    String? name,
    String? phone,
    String? city,
    String? timezone,
  }) async {
    if (phone != null) {
      throw ArgumentError.value(phone, 'phone', 'Tidak dapat diubah.');
    }
    final body = <String, Object?>{};
    if (name != null) body['name'] = name.trim();
    if (city != null) body['city'] = city.trim();
    if (timezone != null) body['timezone'] = timezone.trim();
    if (body.isEmpty) throw ArgumentError('Tidak ada perubahan profil.');
    final response = await api.request(
      'PATCH',
      '/api/v1/auth/profile',
      body: body,
      private: true,
    );
    return _parse(RantauApi.data(response));
  }

  AccountDetails _parse(Map<String, dynamic> json) {
    final name = json['name'];
    final email = json['email'];
    final city = json['city'];
    final timezone = json['timezone'];
    if (name is! String ||
        name.trim().isEmpty ||
        email is! String ||
        email.trim().isEmpty ||
        city is! String ||
        timezone is! String ||
        timezone.trim().isEmpty) {
      throw const ApiFailure('Respons profil tidak valid. Coba lagi.', 502);
    }
    return AccountDetails(
      name: name,
      email: email,
      city: city,
      timezone: timezone,
    );
  }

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
