import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:societybox/core/database/local_cache_service.dart';
import 'package:societybox/core/design_system/app_theme.dart';
import 'package:societybox/core/navigation/app_router.dart';
import 'package:societybox/core/providers/core_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await LocalCacheService().init();
  } catch (e) {
    debugPrint('Local cache init warning: $e');
  }

  String? firebaseError;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    firebaseError = e.toString();
    debugPrint('Firebase init error: $e');
  }

  runApp(
    ProviderScope(
      overrides: [
        firebaseInitErrorProvider.overrideWithValue(firebaseError),
      ],
      child: const SocietyBoxApp(),
    ),
  );
}

class SocietyBoxApp extends ConsumerWidget {
  const SocietyBoxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Society Box',
      debugShowCheckedModeBanner: false,
      theme: SbTheme.light(),
      darkTheme: SbTheme.dark(),
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
