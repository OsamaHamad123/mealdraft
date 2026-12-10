import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class ThemeModeStore {
  ThemeMode read();
  Future<void> write(ThemeMode mode);
}

class PreferencesThemeModeStore implements ThemeModeStore {
  const new(this._preferences);

  static const key = 'theme_mode';

  final SharedPreferencesWithCache _preferences;

  @override
  ThemeMode read() =>
      ThemeMode.values.asNameMap()[_preferences.getString(key)] ??
      ThemeMode.system;

  @override
  Future<void> write(ThemeMode mode) => _preferences.setString(key, mode.name);
}
