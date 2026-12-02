import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum AppLanguage { en, am }

/// Persists and broadcasts the user's UI language preference (English / Amharic).
/// Only static app UI copy uses this; user-entered content is never translated.
class LocaleProvider extends ChangeNotifier {
  LocaleProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'honest_done_language';

  final FlutterSecureStorage _storage;
  AppLanguage _language = AppLanguage.en;

  AppLanguage get language => _language;
  bool get isAmharic => _language == AppLanguage.am;

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      final parsed = raw == 'am' ? AppLanguage.am : AppLanguage.en;
      if (parsed != _language) {
        _language = parsed;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('LocaleProvider.load failed: $error');
    }
  }

  Future<void> setLanguage(AppLanguage language) async {
    if (_language == language) return;
    _language = language;
    notifyListeners();
    try {
      await _storage.write(
        key: _storageKey,
        value: language == AppLanguage.am ? 'am' : 'en',
      );
    } catch (error) {
      debugPrint('LocaleProvider.setLanguage failed: $error');
    }
  }
}
