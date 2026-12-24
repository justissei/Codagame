import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark, or whatever the phone uses. Kept apart from the progress: it
/// belongs to this phone, so signing out leaves it alone.
class AppTheme extends ValueNotifier<ThemeMode> {
  AppTheme([super.value = ThemeMode.system]);

  static const _key = 'app_theme_v1';

  static Future<AppTheme> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = ThemeMode.values.asNameMap()[prefs.getString(_key)];
      return AppTheme(saved ?? ThemeMode.system);
    } catch (e) {
      debugPrint('The saved theme could not be read: $e');
      return AppTheme();
    }
  }

  Future<void> choose(ThemeMode mode) async {
    value = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }
}

String themeModeName(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'Ikut HP',
  ThemeMode.light => 'Terang',
  ThemeMode.dark => 'Gelap',
};
