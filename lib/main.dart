import 'core/services.dart';
// ignore: depend_on_referenced_packages
import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/core/theme/app_theme.dart';
import 'package:scandine/core/utils/app_link_parser.dart';
import 'package:scandine/firebase_options.dart';
import 'package:scandine/features/menu/table_scan_page.dart';
import 'package:scandine/features/auth/splash_page.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const ProviderScope(child: MyApp()));
  unawaited(
    setup(_navigatorKey).catchError((Object e) => debugPrint(e.toString())),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _listenForAppLinks();
  }

  Future<void> _listenForAppLinks() async {
    try {
      final initialLink = await _appLinks.getInitialAppLink();
      if (!mounted) return;
      if (initialLink != null) _openTableLink(initialLink);

      _linkSubscription = _appLinks.uriLinkStream.listen(
        _openTableLink,
        onError: (Object error) {
          debugPrint('App link handling failed: $error');
        },
      );
    } catch (error) {
      debugPrint('Unable to initialize app links: $error');
    }
  }

  void _openTableLink(Uri uri) {
    final tableId = tableIdFromAppLink(uri);
    if (tableId == null) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final navigator = _navigatorKey.currentState;
      if (navigator == null) return;
      navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => TableScanPage(initialTableId: tableId),
        ),
        (route) => false,
      );
    });
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: const SplashPage(),
    );
  }
}
