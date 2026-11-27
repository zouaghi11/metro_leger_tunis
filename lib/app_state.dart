import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'l10n.dart';

/// Bumped when location permission was just granted (the map listens and starts showing the blue dot).
final ValueNotifier<int> locationTick = ValueNotifier<int>(0);

/// User settings persisted on the phone only.
class AppState extends ChangeNotifier {
  SharedPreferences? _p;
  String lang = 'fr';
  bool consentAccepted = false;
  bool shareEnabled = false;
  bool researchConsent = false;
  bool showEstimated = true;      // timetable-only trains: shown by default, drawn faint with a ring (they are estimates)
  bool reduceEffects = false;     // 'light mode': no blur, no vector basemap (for slow phones)
  int authCreatedAtMs = 0;
  int? selectedLine;              // null = the rider has not picked a line yet
  String themeMode = 'system';    // system | light | dark
  bool permissionExplained = false;

  Future<void> load() async {
    final p = _p = await SharedPreferences.getInstance();
    lang = p.getString('lang') ?? 'fr';
    consentAccepted = p.getBool('consent') ?? false;
    shareEnabled = p.getBool('share') ?? false;
    researchConsent = p.getBool('research') ?? false;
    showEstimated = p.getBool('est2') ?? true;
    reduceEffects = p.getBool('lite') ?? false;
    authCreatedAtMs = p.getInt('auth_at') ?? 0;
    themeMode = p.getString('theme') ?? 'system';
    permissionExplained = p.getBool('perm_explained') ?? false;
    final sl = p.getInt('line');
    selectedLine = (sl == null || sl == 0) ? null : sl;
  }

  String t(String key) => tr(lang, key);
  bool get rtl => lang == 'ar';

  ThemeMode get flutterThemeMode => switch (themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void setLang(String l) { lang = l; _p?.setString('lang', l); notifyListeners(); }
  void acceptConsent() { consentAccepted = true; _p?.setBool('consent', true); notifyListeners(); }
  void setShare(bool v) { shareEnabled = v; _p?.setBool('share', v); notifyListeners(); }
  void setResearch(bool v) { researchConsent = v; _p?.setBool('research', v); notifyListeners(); }
  void setShowEstimated(bool v) { showEstimated = v; _p?.setBool('est2', v); notifyListeners(); }
  void setReduceEffects(bool v) { reduceEffects = v; _p?.setBool('lite', v); notifyListeners(); }
  void setAuthCreatedAt(int ms) { authCreatedAtMs = ms; _p?.setInt('auth_at', ms); }
  void setTheme(String m) { themeMode = m; _p?.setString('theme', m); notifyListeners(); }
  void setPermissionExplained(bool v) { permissionExplained = v; _p?.setBool('perm_explained', v); notifyListeners(); }
  void selectLine(int id) { selectedLine = id; _p?.setInt('line', id); notifyListeners(); }
}
