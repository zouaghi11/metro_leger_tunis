import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../app_state.dart';
import '../theme.dart';

/// First launch: plain-language privacy notice. Sharing stays OFF; this only acknowledges the notice.
class ConsentScreen extends StatelessWidget {
  const ConsentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final t = Tok.of(context);
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'fr', label: Text('FR')),
                  ButtonSegment(value: 'ar', label: Text('AR')),
                  ButtonSegment(value: 'en', label: Text('EN')),
                ],
                selected: {app.lang},
                onSelectionChanged: (s) => app.setLang(s.first),
              ),
            ),
            const SizedBox(height: 28),
            Text(app.t('app_name'), style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: t.accent)),
            const SizedBox(height: 8),
            Text(app.t('consent_title'), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Expanded(child: SingleChildScrollView(child: Text(app.t('consent_body'), style: TextStyle(height: 1.5, fontSize: 16, color: t.ink)))),
            const SizedBox(height: 16),
            FilledButton(onPressed: app.acceptConsent, child: Text(app.t('accept'))),
          ]),
        ),
      ),
    );
  }
}
