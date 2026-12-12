part of 'main.dart';

const _apiBase = String.fromEnvironment(
  'ALPHA_ADMIN_API_BASE_URL',
  defaultValue: 'https://alphavpnshop.ru',
);

const _bg = Color(0xFF04070E);
const _panel = Color(0xFF0B1220);
const _panel2 = Color(0xFF121C30);
const _accent = Color(0xFF5FF0C8);
const _accent2 = Color(0xFF6B9BFF);
const _accent3 = Color(0xFFB08CFF);
const _muted = Color(0xFF8FA3BC);
const _danger = Color(0xFFFF6B81);
const _warning = Color(0xFFFFC857);
const _ok = Color(0xFF5FF0C8);

ThemeData buildAdminTheme() {
  return ThemeData(
    brightness: Brightness.dark,
    fontFamily: 'Roboto',
    useMaterial3: true,
    visualDensity: VisualDensity.adaptivePlatformDensity,
    splashFactory: InkSparkle.splashFactory,
    scaffoldBackgroundColor: Colors.transparent,
    colorScheme: const ColorScheme.dark(
      primary: _accent,
      secondary: _accent3,
      surface: _panel,
      surfaceContainerHighest: _panel2,
      error: _danger,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: -.3, color: Colors.white),
    ),
    cardTheme: CardThemeData(
      color: _panel.withValues(alpha: .92),
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: _accent.withValues(alpha: .08)),
      ),
    ),
    dividerTheme: DividerThemeData(color: Colors.white.withValues(alpha: .07), thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: _panel.withValues(alpha: .95),
      indicatorColor: _accent.withValues(alpha: .16),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
        color: s.contains(WidgetState.selected) ? _accent : _muted,
        fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500,
        fontSize: 11,
      )),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: _accent,
        foregroundColor: const Color(0xFF04120E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        textStyle: const TextStyle(fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        side: BorderSide(color: Colors.white.withValues(alpha: .14)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: _panel2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _accent.withValues(alpha: .1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: _accent, width: 1.2),
      ),
    ),
  );
}
