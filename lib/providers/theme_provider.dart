import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

/// Holds the user's theme choice (palette + light/dark/system) and saves it
/// on the device so it is still there next time.
class ThemeProvider extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.light;
  AppPalette _palette = AppTheme.ocean;
  late ThemeData _light;
  late ThemeData _dark;

  ThemeMode get mode => _mode;
  AppPalette get palette => _palette;
  bool get isDark => _mode == ThemeMode.dark;
  ThemeData get lightTheme => _light;
  ThemeData get darkTheme => _dark;

  ThemeProvider() {
    _rebuild();
    _load();
  }

  void _rebuild() {
    _light = AppTheme.build(_palette, Brightness.light);
    _dark = AppTheme.build(_palette, Brightness.dark);
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final m = prefs.getString('themeMode');
      if (m != null) {
        _mode = ThemeMode.values
            .firstWhere((e) => e.name == m, orElse: () => ThemeMode.light);
      } else if (prefs.getBool('isDark') == true) {
        _mode = ThemeMode.dark; // from the old dark-mode switch
      }
      final pid = prefs.getString('palette');
      _palette = AppTheme.palettes
          .firstWhere((p) => p.id == pid, orElse: () => AppTheme.ocean);
      _rebuild();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setMode(ThemeMode m) async {
    _mode = m;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('themeMode', m.name);
    } catch (_) {}
  }

  Future<void> setPalette(AppPalette p) async {
    _palette = p;
    _rebuild();
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('palette', p.id);
    } catch (_) {}
  }

  Future<void> toggle() =>
      setMode(isDark ? ThemeMode.light : ThemeMode.dark);
}
