import 'package:flutter/cupertino.dart'
    show CupertinoPageRoute, CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'app_colors.dart';

class ThemeController extends ChangeNotifier {
  ThemeController(this._themeMode);

  ThemeMode _themeMode;
  ThemeMode get themeMode => _themeMode;

  void updateTheme(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
  }
}

class IosSurface {
  static const card = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(44)),
  );
  static const control = ContinuousRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(28)),
  );
  static const fieldRadius = BorderRadius.all(Radius.circular(14));

  static Color canvas(BuildContext context) =>
      _canvas(Theme.of(context).brightness);
  static Color _canvas(Brightness mode) => mode == Brightness.dark
      ? const Color(0xFF0D1117)
      : const Color(0xFFF2F2F7);
  static Color _panel(Brightness mode) =>
      mode == Brightness.dark ? const Color(0xFF1A2029) : Colors.white;
  static Color _line(Brightness mode) => mode == Brightness.dark
      ? const Color(0xFF2A323D)
      : const Color(0xFFE5E5EA);

  static ShapeDecoration decoration(BuildContext context) {
    final mode = Theme.of(context).brightness;
    return ShapeDecoration(
      color: _panel(mode),
      shape: card.copyWith(
        side: BorderSide(
          color: _line(mode),
          width: mode == Brightness.dark ? 1 : 0.5,
        ),
      ),
      shadows: [
        if (mode == Brightness.light)
          const BoxShadow(
            color: Color(0x070C1730),
            blurRadius: 20,
            offset: Offset(0, 5),
          ),
      ],
    );
  }
}

class IosScrollBehavior extends MaterialScrollBehavior {
  const IosScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

CupertinoPageRoute<T> iosRoute<T>(Widget page) =>
    CupertinoPageRoute<T>(builder: (_) => page);

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final seed = dark ? const Color(0xFF7EBEFF) : AppColors.primary;
  final base = ThemeData(
    colorSchemeSeed: seed,
    brightness: brightness,
    useMaterial3: true,
  );
  final colors = base.colorScheme.copyWith(
    primary: dark ? const Color(0xFF78BAFF) : const Color(0xFF0062CC),
    onPrimary: dark ? const Color(0xFF002950) : Colors.white,
    primaryContainer: dark ? const Color(0xFF17395C) : const Color(0xFFDCEBFF),
    onPrimaryContainer: dark
        ? const Color(0xFFB8DBFF)
        : const Color(0xFF004995),
    tertiary: dark ? const Color(0xFF64D8CA) : const Color(0xFF006F68),
    surface: IosSurface._panel(brightness),
  );
  final canvas = IosSurface._canvas(brightness);
  final panel = IosSurface._panel(brightness);
  final line = IosSurface._line(brightness);
  const rounded = IosSurface.card;
  final field = OutlineInputBorder(
    borderRadius: IosSurface.fieldRadius,
    borderSide: BorderSide(color: line),
  );
  final type = base.textTheme;

  return base.copyWith(
    colorScheme: colors,
    scaffoldBackgroundColor: canvas,
    splashFactory: NoSplash.splashFactory,
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    textTheme: type.copyWith(
      headlineSmall: type.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.55,
      ),
      titleLarge: type.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
      ),
      titleMedium: type.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      bodyMedium: type.bodyMedium?.copyWith(
        fontSize: 15,
        height: 1.4,
        letterSpacing: 0,
      ),
      bodyLarge: type.bodyLarge?.copyWith(height: 1.35, letterSpacing: 0),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      foregroundColor: colors.onSurface,
      centerTitle: false,
      toolbarHeight: 64,
      titleTextStyle: type.titleLarge?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w700,
      ),
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: panel,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: rounded.copyWith(side: BorderSide(color: line)),
      clipBehavior: Clip.antiAlias,
    ),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      minVerticalPadding: 10,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: panel,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: field,
      enabledBorder: field,
      focusedBorder: field.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      errorBorder: field.copyWith(borderSide: BorderSide(color: colors.error)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: IosSurface.control,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 48),
        shape: IosSurface.control,
        side: BorderSide(color: line),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 48),
        shape: IosSurface.control,
      ),
    ),
    dialogTheme: DialogThemeData(backgroundColor: panel, shape: rounded),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: panel,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    pageTransitionsTheme: PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values)
          platform: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
