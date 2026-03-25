import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:project_prm/core/models/app_enums.dart';
import 'package:project_prm/core/view_models/view_model_state.dart';

/// Stores UI settings such as theme mode and persists them locally.
class SettingsViewModel extends ViewModelState {
  SettingsViewModel(this._preferences) {
    _themeMode = _loadThemeMode();
  }

  static const String _themeModeKey = 'theme_mode';
  final SharedPreferences _preferences;
  late ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Toggles between light and dark themes.
  Future<void> toggleTheme() async {
    clearError();
    _themeMode = _themeMode == ThemeMode.dark
        ? ThemeMode.light
        : ThemeMode.dark;
    await _preferences.setString(_themeModeKey, _themeMode.name);
    setStateValue(ViewState.success);
  }

  /// Restores the theme mode from shared preferences.
  ThemeMode _loadThemeMode() {
    final String? value = _preferences.getString(_themeModeKey);
    return ThemeMode.values.firstWhere(
      (ThemeMode mode) => mode.name == value,
      orElse: () => ThemeMode.light,
    );
  }
}
