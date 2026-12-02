import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists and broadcasts the user's light / dark / system theme preference.
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _storageKey = 'honest_done_theme_mode';

  final FlutterSecureStorage _storage;
  ThemeMode _mode = ThemeMode.light;

  ThemeMode get mode => _mode;
  bool get isDark => _mode == ThemeMode.dark;

  Future<void> load() async {
    try {
      final raw = await _storage.read(key: _storageKey);
      final parsed = switch (raw) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
      if (parsed != _mode) {
        _mode = parsed;
        notifyListeners();
      }
    } catch (error) {
      debugPrint('ThemeProvider.load failed: $error');
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    try {
      final value = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await _storage.write(key: _storageKey, value: value);
    } catch (error) {
      debugPrint('ThemeProvider.setThemeMode failed: $error');
    }
  }
}
