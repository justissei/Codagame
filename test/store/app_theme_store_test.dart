import 'package:flutter_test/flutter_test.dart';
import 'package:kodelima/store/app_theme_store.dart';
import 'package:kodelima/store/progress_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('follows the phone until something is chosen', () async {
    SharedPreferences.setMockInitialValues({});
    expect((await AppTheme.load()).value, ThemeMode.system);
  });

  test('a choice survives a restart and signing out', () async {
    SharedPreferences.setMockInitialValues({});
    await (await AppTheme.load()).choose(ThemeMode.dark);
    await (await ProgressStore.load()).clear();
    expect((await AppTheme.load()).value, ThemeMode.dark);
  });

  for (final broken in <Object>['ungu', '', 3]) {
    test('stored "$broken" follows the phone', () async {
      SharedPreferences.setMockInitialValues({'app_theme_v1': broken});
      expect((await AppTheme.load()).value, ThemeMode.system);
    });
  }
}
