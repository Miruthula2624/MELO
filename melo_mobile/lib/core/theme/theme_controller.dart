import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Notifier controlling dynamic application theme mode (System, Light, Dark, AMOLED).
class ThemeController extends ChangeNotifier {
  AppThemeMode _themeMode = AppThemeMode.dark;

  ThemeController({AppThemeMode initialMode = AppThemeMode.dark}) : _themeMode = initialMode;

  AppThemeMode get themeMode => _themeMode;

  ThemeMode get flutterThemeMode {
    switch (_themeMode) {
      case AppThemeMode.system:
        return ThemeMode.system;
      case AppThemeMode.light:
        return ThemeMode.light;
      case AppThemeMode.dark:
      case AppThemeMode.amoled:
        return ThemeMode.dark;
    }
  }

  ThemeData get darkThemeData {
    if (_themeMode == AppThemeMode.amoled) {
      return AppTheme.amoledTheme;
    }
    return AppTheme.darkTheme;
  }

  ThemeData get lightThemeData => AppTheme.lightTheme;

  void setThemeMode(AppThemeMode mode) {
    if (_themeMode != mode) {
      _themeMode = mode;
      notifyListeners();
    }
  }
}
