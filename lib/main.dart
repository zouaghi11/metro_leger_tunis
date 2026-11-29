import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app_state.dart';
import 'config.dart';
import 'data_service.dart';
import 'screens/home_shell.dart';
import 'screens/onboarding.dart';
import 'telemetry_service.dart';
import 'ui/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Warning: Could not load .env: $e');
  }
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // map tile requests that are cancelled while panning throw 'Cancelled': harmless, do not let them spam / crash
  PlatformDispatcher.instance.onError = (error, stack) {
    if (error.toString().contains('Cancelled')) return true;
    debugPrint('UNHANDLED: $error');
    return false;
  };
  await Supabase.initialize(url: Config.supabaseUrl, publishableKey: Config.supabaseKey);
  final sb = Supabase.instance.client;

  final app = AppState();
  await app.load();
  // anonymous identity (needed to call ingest_telemetry; reading public tables works without it)
  try {
    if (sb.auth.currentSession == null) {
      await sb.auth.signInAnonymously();
      app.setAuthCreatedAt(DateTime.now().millisecondsSinceEpoch);
    }
  } catch (_) {}

  final data = DataService(sb);
  final telemetry = TelemetryService(sb, data, app);
  data.init(); // not awaited: the UI shows a loading state

  runApp(MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: app),
      ChangeNotifierProvider.value(value: data),
      ChangeNotifierProvider.value(value: telemetry),
    ],
    child: const MetroApp(),
  ));
}

class MetroApp extends StatelessWidget {
  const MetroApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return MaterialApp(
      title: app.t('app_name'),
      debugShowCheckedModeBanner: false,
      theme: buildTheme(false, app.lang),
      darkTheme: buildTheme(true, app.lang),
      themeMode: app.flutterThemeMode,
      locale: Locale(app.lang),
      supportedLocales: const [Locale('fr'), Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) {
        // transparent system bars, icons that match the theme
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
            statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 420),
        switchInCurve: Curves.easeOutCubic,
        child: KeyedSubtree(key: ValueKey(_stage(app)), child: _page(app)),
      ),
    );
  }

  static int _stage(AppState a) => !a.consentAccepted ? 0 : (!a.permissionExplained ? 1 : (a.selectedLine == null ? 2 : 3));

  static Widget _page(AppState a) {
    switch (_stage(a)) {
      case 0: return const ConsentScreen();
      case 1: return const PermissionIntroScreen();
      case 2: return const LinePickerScreen();
      default: return const HomeShell();
    }
  }
}
