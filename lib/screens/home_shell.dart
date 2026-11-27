import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../ui/glass.dart';
import '../ui/sheets.dart';
import 'map_screen.dart';
import 'settings_screen.dart';
import 'stations_screen.dart';

/// Map / Stations / Settings with a floating glass tab bar over full-bleed content.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tab = 0;
  bool _askedThisLaunch = false;
  bool _sheetOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // the rider has seen the explanation on first launch; from now on we simply check at every start
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPermission(auto: true));
  }

  @override
  void dispose() { WidgetsBinding.instance.removeObserver(this); super.dispose(); }

  /// auto = at app start: show the sheet at most once per launch, and only if location is not allowed.
  Future<void> _checkPermission({bool auto = false}) async {
    if (!mounted || _sheetOpen) return;
    if (auto && _askedThisLaunch) return;
    final p = await Geolocator.checkPermission();
    final ok = p == LocationPermission.whileInUse || p == LocationPermission.always;
    if (ok) return;
    _askedThisLaunch = true;
    if (!mounted) return;
    _sheetOpen = true;
    await showPermissionSheet(
      context,
      blocked: p == LocationPermission.deniedForever,
      onAllowed: () async { locationTick.value++; },
    );
    _sheetOpen = false;
  }

  Future<void> _needPermission() => _checkPermission();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final bottom = MediaQuery.of(context).padding.bottom;
    final pages = <Widget>[
      MapScreen(onNeedPermission: _needPermission),
      const StationsScreen(),
      SettingsScreen(onNeedPermission: _needPermission),
    ];
    return Scaffold(
      extendBody: true,
      body: Stack(children: [
        Positioned.fill(
          child: IndexedStack(index: _tab, children: pages),
        ),
        Positioned(
          left: 16, right: 16, bottom: bottom + 12,
          child: GlassNavBar(
            index: _tab,
            onChanged: (i) => setState(() => _tab = i),
            items: [
              (Icons.map_outlined, Icons.map_rounded, app.t('tab_map')),
              (Icons.linear_scale_rounded, Icons.linear_scale_rounded, app.t('tab_stations')),
              (Icons.tune_rounded, Icons.tune_rounded, app.t('tab_settings')),
            ],
          ),
        ),
      ]),
    );
  }
}
