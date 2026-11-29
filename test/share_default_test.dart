import 'package:flutter_test/flutter_test.dart';
import 'package:metro_leger_live/app_state.dart';
import 'package:metro_leger_live/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sharing defaults on and ignores the legacy preference', () async {
    SharedPreferences.setMockInitialValues({'share': false});
    final app = AppState();

    await app.load();

    expect(app.shareEnabled, isTrue);
    app.setShare(false);
    expect((await SharedPreferences.getInstance()).getBool('share2'), isFalse);
    app.dispose();
  });

  test(
      'consent explains the default sharing setting in all supported languages',
      () {
    for (final language in ['fr', 'ar', 'en']) {
      expect(tr(language, 'consent_body'),
          contains(tr(language, 'consent_share_default')));
    }
    expect(tr('en', 'consent_share_default'),
        contains('Sharing is ON by default'));
  });
}
