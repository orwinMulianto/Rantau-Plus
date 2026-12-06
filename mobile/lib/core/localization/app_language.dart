import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class LanguageStore {
  Future<String?> read();
  Future<void> write(String? language);
}

class DeviceLanguageStore implements LanguageStore {
  DeviceLanguageStore();
  SharedPreferencesAsync? _cached;
  SharedPreferencesAsync get _preferences =>
      _cached ??= SharedPreferencesAsync();
  static const _key = 'rantau.preferences.language.v1';
  @override
  Future<String?> read() => _preferences.getString(_key);
  @override
  Future<void> write(String? language) => language == null
      ? _preferences.remove(_key)
      : _preferences.setString(_key, language);
}

/// One language preference for authentication and the signed-in workspace.
/// It is intentionally independent of account/session storage and logout.
class AppLanguage extends ChangeNotifier with WidgetsBindingObserver {
  AppLanguage({required LanguageStore store}) : _store = store;
  static AppLanguage instance = AppLanguage(store: DeviceLanguageStore());
  final LanguageStore _store;
  String? _selected;
  Locale _device = const Locale('id');
  Future<void>? _initializing;
  bool saving = false, storageFailed = false;
  String? get selected => _selected;
  Locale get locale => Locale(_selected ?? _supported(_device.languageCode));
  static String _supported(String value) => value == 'en' ? 'en' : 'id';
  Future<void> initialize() => _initializing ??= _load();
  Future<void> _load() async {
    _device = WidgetsBinding.instance.platformDispatcher.locale;
    WidgetsBinding.instance.addObserver(this);
    try {
      final value = await _store.read();
      _selected = value == 'en' || value == 'id' ? value : null;
    } catch (_) {
      storageFailed = true;
    }
    notifyListeners();
  }

  Future<bool> select(String? language) async {
    if (saving || (language != null && language != 'id' && language != 'en')) {
      return false;
    }
    _selected = language;
    saving = true;
    storageFailed = false;
    notifyListeners();
    try {
      await _store.write(language);
      return true;
    } catch (_) {
      storageFailed = true;
      return false;
    } finally {
      saving = false;
      notifyListeners();
    }
  }

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    _device = locales.first;
    if (_selected == null) notifyListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
