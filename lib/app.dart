import 'package:material_ui/material_ui.dart';

import 'core/app_config.dart';
import 'core/theme.dart';
import 'screens/news_screen.dart';
import 'services/presence_service.dart';
import 'services/session_service.dart';
import 'services/theme_service.dart';

/// Lets the app jump back to the news screen from anywhere (used when the
/// app goes to the background, so the chat is never the last screen).
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class DailyNewsApp extends StatelessWidget {
  const DailyNewsApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Light, dark or the phone's own setting - the picker lives in the 3-dot menu.
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) => MaterialApp(
        navigatorKey: appNavigatorKey,
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(Brightness.light),
        darkTheme: buildAppTheme(Brightness.dark),
        themeMode: ThemeController.instance.mode,
        home: const BootstrapScreen(),
      ),
    );
  }
}

/// Signs in anonymously (silent), then shows the news screen.
/// While the app is open it also sends the "last seen" heartbeat.
class BootstrapScreen extends StatefulWidget {
  const BootstrapScreen({super.key});

  @override
  State<BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<BootstrapScreen>
    with WidgetsBindingObserver {
  final PresenceService _presence = PresenceService();

  String? _uid;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presence.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_uid == null) return;
    if (state == AppLifecycleState.resumed) {
      _presence.start();
    } else {
      // Leaving the app (home, recents, another app): close the chat, the PIN
      // screen and every dialog, so the last screen - and the preview in the
      // recents screen - is always the news screen. The user has to long-press
      // the title and enter the PIN again to get back to the chat.
      _presence.stop(touch: true);
      appNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    }
  }

  Future<void> _boot() async {
    if (!AppConfig.isConfigured) {
      setState(() => _loading = false);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final uid = await SessionService.ensureUser();
      if (!mounted) return;
      setState(() {
        _uid = uid;
        _loading = false;
      });
      _presence.start();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfig.isConfigured) {
      return const SetupNeededScreen();
    }

    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.navy,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    if (_error != null) {
      final p = AppPalette.of(context);
      return Scaffold(
        backgroundColor: p.page,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off_rounded, size: 52, color: p.muted),
                const SizedBox(height: 14),
                Text(
                  'Check your internet connection',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: p.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Daily News needs the internet to start. '
                  'Turn it on and tap refresh.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: p.sub),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: _boot,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Refresh'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return NewsScreen(uid: _uid!);
  }
}

/// Shown until lib/core/app_config.dart has the Supabase URL and anon key.
class SetupNeededScreen extends StatelessWidget {
  const SetupNeededScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daily News - setup')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          Icon(Icons.key, size: 46, color: AppColors.navy),
          SizedBox(height: 12),
          Text(
            'One last step: connect the backend',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 10),
          Text(
            '1. Create a free project on supabase.com.\n'
            '2. SQL Editor -> paste supabase/schema.sql -> Run.\n'
            '3. Authentication -> Providers -> turn ON "Anonymous sign-ins".\n'
            '4. Project Settings -> API: copy the Project URL and the anon public key.\n'
            '5. Paste both into lib/core/app_config.dart, then rebuild the app.',
            style: TextStyle(fontSize: 14, height: 1.5, color: Colors.black87),
          ),
          SizedBox(height: 14),
          Text(
            'The full guide with screenshots-free steps is in Daily_News_Setup_Guide.pdf.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
