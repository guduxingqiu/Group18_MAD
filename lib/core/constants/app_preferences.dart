import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

class AppPreferences extends ThemeController {
  AppPreferences(this._storage) : super(_storedMode(_storage));

  static ThemeMode _storedMode(SharedPreferences storage) {
    final saved = storage.getString('appearance.theme');
    return ThemeMode.values.asNameMap()[saved] ??
        switch (storage.getBool('appearance.dark')) {
          true => ThemeMode.dark,
          false => ThemeMode.light,
          null => ThemeMode.system,
        };
  }

  final SharedPreferences _storage;

  static const languages = {
    'en': 'English',
    'ms': 'Bahasa Melayu',
    'zh': '简体中文',
  };
  static final locales = languages.keys.map(Locale.new).toList(growable: false);

  Locale get locale {
    final code = _storage.getString('appearance.language');
    return Locale(languages.containsKey(code) ? code! : 'en');
  }

  Future<void> setTheme(ThemeMode mode) async {
    final saved = _storage.setString('appearance.theme', mode.name);
    updateTheme(mode);
    await saved;
  }

  Future<void> setLanguage(String code) async {
    if (!languages.containsKey(code)) return;
    final saved = _storage.setString('appearance.language', code);
    notifyListeners();
    await saved;
  }
}
