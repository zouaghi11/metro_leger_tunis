import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:metro_leger_live/app_state.dart';
import 'package:metro_leger_live/main.dart';

void main() {
  testWidgets('MetroApp smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final app = AppState();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: app,
        child: const MetroApp(),
      ),
    );

    expect(find.byType(MetroApp), findsOneWidget);
  });
}
