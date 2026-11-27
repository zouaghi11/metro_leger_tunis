import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens. Colour carries meaning only:
///   line colour = which line, accent = actions, amber = possible problem, red = confirmed problem.
class Tok {
  final bool dark;
  const Tok(this.dark);
  static Tok of(BuildContext c) => Tok(Theme.of(c).brightness == Brightness.dark);

  // surfaces (used where there is no map behind)
  Color get bg => dark ? const Color(0xFF0A0F12) : const Color(0xFFF2F4F6);
  Color get bgTop => dark ? const Color(0xFF111A1F) : const Color(0xFFE8F1F2);
  Color get ink => dark ? const Color(0xFFF1F5F4) : const Color(0xFF0E1A1D);
  Color get inkSoft => dark ? const Color(0xB3F1F5F4) : const Color(0xA30E1A1D);
  Color get inkFaint => dark ? const Color(0x66F1F5F4) : const Color(0x590E1A1D);
  Color get hair => dark ? const Color(0x24FFFFFF) : const Color(0x14000000);

  Color get accent => dark ? const Color(0xFF3DDBB0) : const Color(0xFF0A8F6C);
  Color get onAccent => dark ? const Color(0xFF04231B) : Colors.white;
  Color get warn => dark ? const Color(0xFFFFB84D) : const Color(0xFFC77700);
  Color get danger => dark ? const Color(0xFFFF7D72) : const Color(0xFFD1342A);
  Color get ok => dark ? const Color(0xFF5BE49B) : const Color(0xFF14935B);

  // glass
  Color get glassFillA => dark ? const Color(0x2EFFFFFF) : const Color(0xB8FFFFFF);
  Color get glassFillB => dark ? const Color(0x12FFFFFF) : const Color(0x80FFFFFF);
  Color get glassEdgeHi => dark ? const Color(0x80FFFFFF) : const Color(0xE6FFFFFF);
  Color get glassEdgeLo => dark ? const Color(0x1FFFFFFF) : const Color(0x33FFFFFF);
  Color get glassShadow => dark ? const Color(0x73000000) : const Color(0x2E0B2A30);

  static const double rCard = 26;
  static const double rPill = 40;
  static const double gutter = 16;
}

TextTheme buildText(bool dark, String lang, TextTheme base) {
  final t = Tok(dark);
  final tt = lang == 'ar' ? GoogleFonts.notoSansArabicTextTheme(base) : GoogleFonts.interTextTheme(base);
  return tt.apply(bodyColor: t.ink, displayColor: t.ink);
}

ThemeData buildTheme(bool dark, String lang) {
  final t = Tok(dark);
  final base = dark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  final text = buildText(dark, lang, base.textTheme);
  final scheme = ColorScheme.fromSeed(seedColor: t.accent, brightness: dark ? Brightness.dark : Brightness.light)
      .copyWith(primary: t.accent, onPrimary: t.onAccent, surface: t.bg, onSurface: t.ink, outline: t.hair);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    textTheme: text,
    splashFactory: InkSparkle.splashFactory,
    dividerTheme: DividerThemeData(color: t.hair, thickness: 1, space: 1),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : (dark ? const Color(0x33FFFFFF) : const Color(0x33000000))),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent, foregroundColor: t.onAccent, minimumSize: const Size.fromHeight(56),
        shape: const StadiumBorder(),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: t.accent, minimumSize: const Size(48, 48))),
  );
}
