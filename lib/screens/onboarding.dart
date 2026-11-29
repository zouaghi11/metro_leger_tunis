import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../ui/glass.dart';
import '../ui/sheets.dart';
import '../ui/tokens.dart';

/// Hero icon or custom image on a glass disc
class _Hero extends StatelessWidget {
  final IconData? icon;
  final String? imageAsset;
  const _Hero({this.icon, this.imageAsset}) : assert(icon != null || imageAsset != null);

  @override
  Widget build(BuildContext context) {
    final t = Tok.of(context);
    return SizedBox(
      width: 112, height: 112,
      child: Glass(
        radius: 56, blur: 20,
        child: Center(
          child: imageAsset != null
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(56),
                  child: Image.asset(imageAsset!, width: 72, height: 72, fit: BoxFit.contain),
                )
              : ShaderMask(
                  shaderCallback: (r) => LinearGradient(colors: [t.accent, const Color(0xFF3B82F6)]).createShader(r),
                  child: Icon(icon, size: 56, color: Colors.white),
                ),
        ),
      ),
    );
  }
}

Widget _langPicker(BuildContext context, AppState app) {
  final t = Tok.of(context);
  return Row(mainAxisAlignment: MainAxisAlignment.end, children: [
    for (final l in const [('fr', 'FR'), ('ar', 'AR'), ('en', 'EN')])
      Padding(
        padding: const EdgeInsetsDirectional.only(start: 8),
        child: GlassPill(
          tint: app.lang == l.$1 ? t.accent : null,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          onTap: () => app.setLang(l.$1),
          child: Text(l.$2, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: t.ink)),
        ),
      ),
  ]);
}

// ------------------------------------------------------------------------------------------------ 1. notice
class ConsentScreen extends StatelessWidget {
  const ConsentScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Tok.of(context);
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _langPicker(context, app),
              const SizedBox(height: 26),
              const _Hero(imageAsset: 'assets/icon/app_icon.png'),
              const SizedBox(height: 22),
              Text(app.t('app_name'), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: t.accent)),
              const SizedBox(height: 6),
              Text(app.t('consent_title'), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: t.ink, height: 1.1)),
              const SizedBox(height: 16),
              Expanded(
                child: Glass(
                  radius: 26, padding: const EdgeInsets.all(18),
                  child: SingleChildScrollView(
                    child: Text(app.t('consent_body'), style: TextStyle(height: 1.5, fontSize: 15.5, color: t.ink)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: app.acceptConsent, child: Text(app.t('accept'))),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------------ 2. location
/// First launch only: explains, then asks. If the rider says no, the map still works and the app asks again at the next start.
class PermissionIntroScreen extends StatelessWidget {
  const PermissionIntroScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Tok.of(context);
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _langPicker(context, app),
              const Spacer(),
              const _Hero(icon: Icons.my_location_rounded),
              const SizedBox(height: 26),
              Text(app.t('perm_title'), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: t.ink, height: 1.1)),
              const SizedBox(height: 12),
              Text(app.t('perm_body'), style: TextStyle(fontSize: 17, height: 1.5, color: t.inkSoft)),
              const SizedBox(height: 18),
              Glass(
                radius: 22, padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Icon(Icons.lock_outline_rounded, color: t.accent),
                  const SizedBox(width: 12),
                  Expanded(child: Text(app.t('perm_privacy'), style: TextStyle(fontSize: 14, height: 1.4, color: t.ink))),
                ]),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () async {
                  final p = await Geolocator.requestPermission();
                  app.setPermissionExplained(true);
                  if (p == LocationPermission.whileInUse || p == LocationPermission.always) {
                    app.setShare(true);
                    locationTick.value++;
                  }
                },
                child: Text(app.t('perm_allow')),
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => app.setPermissionExplained(true),
                  child: Text(app.t('not_now'), style: TextStyle(color: t.inkSoft, fontWeight: FontWeight.w700)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------------------------------------ 3. line
class LinePickerScreen extends StatelessWidget {
  const LinePickerScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Tok.of(context);
    return Scaffold(
      body: AuroraBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
            children: [
              _langPicker(context, app),
              const SizedBox(height: 30),
              Text(app.t('choose_line'), style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: t.ink, height: 1.1)),
              const SizedBox(height: 10),
              Text(app.t('choose_line_sub'), style: TextStyle(fontSize: 16, height: 1.45, color: t.inkSoft)),
              const SizedBox(height: 24),
              LinePickerList(onPick: app.selectLine),
            ],
          ),
        ),
      ),
    );
  }
}
