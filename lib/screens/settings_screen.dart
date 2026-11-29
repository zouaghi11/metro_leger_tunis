import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_state.dart';
import '../telemetry_service.dart';
import '../ui/glass.dart';
import '../ui/tokens.dart';
import '../ui/widgets.dart';

class SettingsScreen extends StatelessWidget {
  final Future<void> Function() onNeedPermission;
  const SettingsScreen({super.key, required this.onNeedPermission});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final tele = context.watch<TelemetryService>();
    final t = Tok.of(context);
    final topPad = MediaQuery.of(context).padding.top;

    Widget group(List<Widget> rows) => Glass(
          radius: 26,
          child: Column(children: [
            for (var i = 0; i < rows.length; i++) ...[
              rows[i],
              if (i != rows.length - 1) Divider(indent: 18, endIndent: 18, color: t.hair),
            ],
          ]),
        );

    Widget tile({required String title, String? sub, Widget? trailing, VoidCallback? onTap, Color? titleColor}) => Pressable(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: titleColor ?? t.ink)),
                if (sub != null) Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(sub, style: TextStyle(fontSize: 13, height: 1.35, color: t.inkSoft)),
                ),
              ])),
              if (trailing != null) ...[const SizedBox(width: 12), trailing],
            ]),
          ),
        );

    Widget seg(List<(String, String)> opts, String value, ValueChanged<String> on) => Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
          child: SegmentedButton<String>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(side: BorderSide(color: t.hair)),
            segments: [for (final o in opts) ButtonSegment(value: o.$1, label: Text(o.$2))],
            selected: {value},
            onSelectionChanged: (s) => on(s.first),
          ),
        );

    return AuroraBackground(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(16, topPad + 14, 16, 68 + 12 + MediaQuery.of(context).padding.bottom + 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(app.t('tab_settings'), style: TextStyle(fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: t.ink)),
          ),

          SectionLabel(app.t('sec_sharing')),
          group([
            tile(
              title: app.t('share_title'), sub: app.t('share_sub'),
              trailing: Switch.adaptive(
                value: app.shareEnabled,
                onChanged: (v) async {
                  if (v) {
                    app.setShare(true);
                    final ok = await tele.start();
                    if (!ok && tele.message == 'perm_denied') await onNeedPermission();
                    if (!ok && tele.message != null && tele.message != 'perm_denied' && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(app.t(tele.message!))));
                    }
                  } else {
                    await tele.stop();
                  }
                },
              ),
            ),
            tile(
              title: app.t('research'), sub: app.t('research_sub'),
              trailing: Switch.adaptive(value: app.researchConsent, onChanged: (v) => tele.setResearchConsent(v)),
            ),
            if (tele.sentPoints > 0)
              tile(title: '${tele.sentPoints} ${app.t('sent_points')}'),
          ]),

          SectionLabel(app.t('sec_display')),
          group([
            tile(title: app.t('language')),
            seg(const [('fr', 'Français'), ('ar', 'العربية'), ('en', 'English')], app.lang, app.setLang),
          ]),
          const SizedBox(height: 12),
          group([
            tile(title: app.t('appearance')),
            seg([('system', app.t('theme_system')), ('light', app.t('theme_light')), ('dark', app.t('theme_dark'))], app.themeMode, app.setTheme),
          ]),
          const SizedBox(height: 12),
          group([
            tile(
              title: app.t('show_est'), sub: app.t('show_est_sub'),
              trailing: Switch.adaptive(value: app.showEstimated, onChanged: app.setShowEstimated),
            ),
            tile(
              title: app.t('lite'), sub: app.t('lite_sub'),
              trailing: Switch.adaptive(value: app.reduceEffects, onChanged: app.setReduceEffects),
            ),
          ]),

          SectionLabel(app.t('sec_privacy')),
          group([
            tile(
              title: app.t('delete_data'), titleColor: t.danger,
              onTap: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog.adaptive(
                    title: Text(app.t('delete_data')),
                    content: Text(app.t('delete_confirm')),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(app.t('cancel'))),
                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(app.t('delete_data'))),
                    ],
                  ),
                );
                if (ok == true) {
                  await tele.stop();
                  final done = await tele.deleteMyData();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done ? app.t('deleted') : app.t('offline_banner'))));
                  }
                }
              },
            ),
            tile(title: app.t('privacy_notice'), trailing: Icon(Icons.chevron_right_rounded, color: t.inkFaint),
                onTap: () => _about(context, app)),
          ]),

          const SizedBox(height: 22),
          Center(child: Text('Métro Léger Live · v0.3', style: TextStyle(fontSize: 12, color: t.inkFaint))),
          const SizedBox(height: 4),
          Center(
            child: GestureDetector(
              onTap: () => launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'), mode: LaunchMode.externalApplication),
              child: Text(app.t('map_credit'), style: TextStyle(fontSize: 12, color: t.inkFaint, decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }

  void _about(BuildContext context, AppState app) {
    showGlassSheet(context, builder: (ctx) {
      final t = Tok.of(ctx);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(app.t('privacy_notice'), style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: t.ink)),
          const SizedBox(height: 12),
          Text(app.t('consent_body'), style: TextStyle(fontSize: 15.5, height: 1.5, color: t.ink)),
          const SizedBox(height: 14),
          Text(app.t('about_body'), style: TextStyle(fontSize: 15.5, height: 1.5, color: t.inkSoft)),
        ]),
      );
    });
  }
}
