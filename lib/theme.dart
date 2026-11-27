import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// One restrained palette: warm neutrals + a single deep green accent. Colour is reserved for meaning:
/// green = the line / observed, amber = possible disruption, red = likely/confirmed disruption.
class Tok {
  final bool dark;
  const Tok(this.dark);

  Color get bg => dark ? const Color(0xFF0E1412) : const Color(0xFFF5F4F0);
  Color get surface => dark ? const Color(0xFF171F1C) : Colors.white;
  Color get surfaceHi => dark ? const Color(0xFF1F2925) : const Color(0xFFEFEDE7);
  Color get ink => dark ? const Color(0xFFE8EEEA) : const Color(0xFF14201B);
  Color get inkSoft => dark ? const Color(0xFF9DAAA3) : const Color(0xFF5B6861);
  Color get hair => dark ? const Color(0xFF2A3631) : const Color(0xFFDEDBD2);
  Color get accent => dark ? const Color(0xFF4FC3A1) : const Color(0xFF0B6E4F);
  Color get onAccent => dark ? const Color(0xFF08211A) : Colors.white;
  Color get warn => dark ? const Color(0xFFF2A93B) : const Color(0xFFB86E00);
  Color get danger => dark ? const Color(0xFFFF7A70) : const Color(0xFFB3261E);

  static Tok of(BuildContext c) => Tok(Theme.of(c).brightness == Brightness.dark);
}

ThemeData buildTheme(bool dark, String lang) {
  final t = Tok(dark);
  final base = dark ? ThemeData.dark(useMaterial3: true) : ThemeData.light(useMaterial3: true);
  // Inter for Latin; Noto Sans Arabic when the UI is Arabic
  final text = lang == 'ar'
      ? GoogleFonts.notoSansArabicTextTheme(base.textTheme)
      : GoogleFonts.interTextTheme(base.textTheme);
  final scheme = ColorScheme.fromSeed(seedColor: t.accent, brightness: dark ? Brightness.dark : Brightness.light).copyWith(
    primary: t.accent, onPrimary: t.onAccent, surface: t.surface, onSurface: t.ink, outline: t.hair,
  );
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: t.bg,
    textTheme: text.apply(bodyColor: t.ink, displayColor: t.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: t.bg, foregroundColor: t.ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w600, color: t.ink, fontSize: 20),
    ),
    dividerTheme: DividerThemeData(color: t.hair, thickness: 1, space: 1),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surface, indicatorColor: t.accent.withValues(alpha: 0.14), elevation: 0, height: 64,
      labelTextStyle: WidgetStatePropertyAll(text.labelMedium?.copyWith(fontWeight: FontWeight.w600)),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.onAccent : t.inkSoft),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? t.accent : t.surfaceHi),
      trackOutlineColor: WidgetStatePropertyAll(t.hair),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: t.accent, foregroundColor: t.onAccent, minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface, surfaceTintColor: Colors.transparent, showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
  );
}

/// Tabular figures so ETAs do not jitter while they count down.
const tabular = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
