part of 'main.dart';

const kApi = String.fromEnvironment(
  'ALPHA_ADMIN_API_BASE_URL',
  defaultValue: 'https://alphavpnshop.ru',
);

const kVoid = Color(0xFF07060C);
const kSurface = Color(0xFF12101A);
const kElev = Color(0xFF1A1726);
const kNeon = Color(0xFF00E5C0);
const kHot = Color(0xFFFF3D81);
const kLilac = Color(0xFFA78BFA);
const kFog = Color(0xFF9B97A8);
const kWarn = Color(0xFFFFB020);

ThemeData neonTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Roboto',
    scaffoldBackgroundColor: kVoid,
    colorScheme: const ColorScheme.dark(
      primary: kNeon,
      secondary: kHot,
      tertiary: kLilac,
      surface: kSurface,
      error: kHot,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -.4),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kNeon,
        foregroundColor: kVoid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .6),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kElev,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: kNeon, width: 1.4),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );
}
