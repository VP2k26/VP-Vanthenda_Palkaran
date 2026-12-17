import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/config/app_config.dart';
import 'core/database/hive_service.dart';
import 'core/database/supabase_service.dart';
import 'core/theme/app_theme.dart';
import 'core/routing/app_router.dart';

/// Holds any non-null local initialization error so SplashScreen can offer a
/// controlled Retry recovery UI instead of hanging on the native launch screen.
final startupInitErrorProvider = StateProvider<String?>((ref) => null);

Future<String?> initializeEssentialAppServices() async {
  final sw = Stopwatch()..start();
  if (kDebugMode) {
    debugPrint('[STARTUP] Application initialization started');
  }

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[STARTUP] Env load warning: ${e.runtimeType}');
    }
  }

  String? localError;
  await Future.wait([
    () async {
      try {
        await HiveService.init();
        if (kDebugMode) {
          debugPrint(
            '[HIVE] Required boxes opened (${sw.elapsedMilliseconds}ms)',
          );
        }
      } catch (e) {
        localError = 'local_storage_init_failed';
        if (kDebugMode) {
          debugPrint('[HIVE] Initialization failed: ${e.runtimeType}');
        }
      }
    }(),
    () async {
      if (SupabaseService.isInitialized) return;
      try {
        if (AppConfig.supabaseUrl.isNotEmpty &&
            AppConfig.supabaseAnonKey.isNotEmpty) {
          await Supabase.initialize(
            url: AppConfig.supabaseUrl,
            anonKey: AppConfig.supabaseAnonKey,
          ).timeout(const Duration(seconds: 6));
          if (kDebugMode) {
            debugPrint(
              '[STARTUP] Supabase initialized (${sw.elapsedMilliseconds}ms)',
            );
          }
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[STARTUP] Supabase init warning: ${e.runtimeType}');
        }
      }
    }(),
  ]);

  // Initialize Firebase in background so it never blocks first frame
  Firebase.initializeApp().catchError((e) {
    if (kDebugMode) {
      debugPrint('[STARTUP] Firebase init warning: ${e.runtimeType}');
    }
    return null as dynamic;
  });

  if (kDebugMode) {
    debugPrint('[STARTUP] Core init finished in ${sw.elapsedMilliseconds}ms');
  }
  return localError;
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final initError = await initializeEssentialAppServices();

  runApp(
    ProviderScope(
      overrides: [startupInitErrorProvider.overrideWith((ref) => initError)],
      child: const VanthendaPaalkaranApp(),
    ),
  );
}

class VanthendaPaalkaranApp extends ConsumerWidget {
  const VanthendaPaalkaranApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConfig.appName,
      theme: AppTheme.lightTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: (context, child) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          final currentFocus = FocusScope.of(context);
          if (!currentFocus.hasPrimaryFocus &&
              currentFocus.focusedChild != null) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
        },
        child: child ?? const SizedBox.shrink(),
      ),
    );
  }
}
