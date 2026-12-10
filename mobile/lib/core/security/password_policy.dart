/// Policy for newly created/changed passwords; login keeps legacy compatibility.
/// Length bounds must match the backend (`backend/internal/modules/auth/secrets.go`).
abstract final class PasswordPolicy {
  static const minLength = 15;
  static const maxLength = 128;
  static const description =
      '15–128 karakter, minimal 1 huruf kapital (A–Z) dan 1 simbol, tanpa spasi.';
  // Unicode White_Space, matching Go unicode.IsSpace.
  static final _spaces = RegExp(
    r'[\u0009-\u000D\u0020\u0085\u00A0\u1680\u2000-\u200A\u2028\u2029\u202F\u205F\u3000]',
    unicode: true,
  );
  static final _upper = RegExp(r'[A-Z]');
  static final _symbol = RegExp(r'[\x21-\x2F\x3A-\x40\x5B-\x60\x7B-\x7E]');

  static String? validate(String? value) {
    final text = value ?? '';
    if (text.isEmpty) return 'Kata sandi wajib diisi.';
    if (_spaces.hasMatch(text)) {
      return 'Kata sandi tidak boleh mengandung spasi.';
    }
    if (text.runes.length < minLength) {
      return 'Kata sandi minimal 15 karakter.';
    }
    if (text.runes.length > maxLength) {
      return 'Kata sandi maksimal 128 karakter.';
    }
    if (!_upper.hasMatch(text)) {
      return 'Sertakan minimal 1 huruf kapital (A–Z).';
    }
    if (!_symbol.hasMatch(text)) {
      return 'Sertakan minimal 1 simbol, misalnya !, @, #, atau %.';
    }
    return null;
  }
}
