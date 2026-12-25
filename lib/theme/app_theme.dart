import 'package:material_ui/material_ui.dart';

import 'palette.dart';

/// For everything the learner reads or types as code.
const codeFont = 'Atkinson Hyperlegible Mono';

/// For a [FilledButton] beside other text: smaller, still 48 to the touch.
final smallButton = FilledButton.styleFrom(
  minimumSize: const Size(48, 36),
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
  tapTargetSize: MaterialTapTargetSize.padded,
  textStyle: const TextStyle(
    fontFamily: 'Lexend',
    fontSize: 13,
    fontWeight: FontWeight.w500,
  ),
);

/// Material 3 theme for one Lantai tegel palette: flat, no elevation.
ThemeData buildTheme(Palette p, Brightness b) {
  TextStyle style(double size, FontWeight weight, Color color) => TextStyle(
    fontFamily: 'Lexend',
    fontSize: size,
    fontWeight: weight,
    color: color,
  );
  final radius6 = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(6),
  );
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(6),
    borderSide: BorderSide(color: color, width: width),
  );

  WidgetStateColor picked(Color on, Color off) => WidgetStateColor.resolveWith(
    (states) => states.contains(WidgetState.selected) ? on : off,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: 'Lexend',
    colorScheme: ColorScheme.fromSeed(seedColor: p.action, brightness: b)
        .copyWith(
          primary: p.action,
          onPrimary: p.onAction,
          surface: p.surface,
          onSurface: p.ink,
        ),
    scaffoldBackgroundColor: p.ground,
    // The Android default sparkle is a visual effect the spec bans.
    splashFactory: InkRipple.splashFactory,
    textTheme: TextTheme(
      bodySmall: style(13, FontWeight.w400, p.inkMuted),
      bodyMedium: style(16, FontWeight.w400, p.ink),
      labelLarge: style(16, FontWeight.w500, p.ink),
      titleMedium: style(18, FontWeight.w600, p.ink),
      headlineSmall: style(24, FontWeight.w600, p.ink).copyWith(height: 1.25),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.action,
        foregroundColor: p.onAction,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: radius6,
        elevation: 0,
        textStyle: const TextStyle(
          fontFamily: 'Lexend',
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: b == Brightness.light ? p.action : p.ink,
        minimumSize: const Size(48, 48),
        shape: radius6,
        textStyle: style(16, FontWeight.w500, p.action),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        foregroundColor: p.ink,
        selectedBackgroundColor: p.action,
        selectedForegroundColor: p.onAction,
        side: BorderSide(color: p.inkMuted),
        minimumSize: const Size(44, 48),
        padding: EdgeInsets.zero,
        shape: radius6,
        textStyle: style(16, FontWeight.w500, p.ink),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: p.surface,
      labelStyle: style(16, FontWeight.w400, p.inkMuted),
      helperStyle: style(13, FontWeight.w400, p.inkMuted),
      errorStyle: style(13, FontWeight.w400, p.error),
      errorMaxLines: 3,
      enabledBorder: border(p.inkMuted, 1),
      focusedBorder: border(p.action, 2),
      errorBorder: border(p.error, 1),
      focusedErrorBorder: border(p.error, 2),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: p.surface,
      height: 72,
      elevation: 0,
      indicatorColor: p.tileEmpty,
      indicatorShape: radius6,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) =>
            (states.contains(WidgetState.selected)
                    ? style(12, FontWeight.w500, p.ink)
                    : style(12, FontWeight.w400, p.inkMuted))
                .copyWith(letterSpacing: 0),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? p.ink : p.inkMuted,
        ),
      ),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: p.ink,
      unselectedLabelColor: p.inkMuted,
      labelStyle: style(16, FontWeight.w500, p.ink),
      unselectedLabelStyle: style(16, FontWeight.w400, p.inkMuted),
      indicatorColor: p.action,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: p.tileEmpty,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      elevation: 0,
      shape: radius6,
      titleTextStyle: style(18, FontWeight.w600, p.ink),
      contentTextStyle: style(16, FontWeight.w400, p.ink),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: picked(p.onAction, p.inkMuted),
      trackColor: picked(p.action, p.tileEmpty),
      trackOutlineColor: picked(p.action, p.inkMuted),
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.surface,
      elevation: 0,
      shape: radius6,
      helpTextStyle: style(16, FontWeight.w500, p.ink),
      hourMinuteShape: radius6,
      hourMinuteColor: picked(p.action, p.tileEmpty),
      hourMinuteTextColor: picked(p.onAction, p.ink),
      hourMinuteTextStyle: style(44, FontWeight.w600, p.ink),
      timeSelectorSeparatorColor: WidgetStatePropertyAll(p.ink),
      dialBackgroundColor: p.tileEmpty,
      dialHandColor: p.action,
      dialTextColor: picked(p.onAction, p.ink),
      dialTextStyle: style(16, FontWeight.w400, p.ink),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.ground,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    extensions: [p],
  );
}
