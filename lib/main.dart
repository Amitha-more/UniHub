import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:dynamic_color/dynamic_color.dart';
import 'screens/dashboard_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'services/notification_service.dart';
import 'services/event_service.dart'; // Added for event cleanup
import 'screens/notes_screen.dart';
import 'theme/app_theme.dart';
import 'services/connectivity_service.dart';
import 'services/navigation_service.dart';
import 'firebase_options.dart';

Future<void> main() async {
  await runZonedGuarded<Future<void>>(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await dotenv.load(fileName: ".env");

    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      //Forward to Crashlytics
      debugPrint('[FlutterError] ${details.exceptionAsString()}');
    };

    ui.PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      //Forward to Crashlytics
      debugPrint('[PlatformDispatcher] $error');
      return true; // handled
    };

    // Initialize Firebase using generated options for the current platform
    // Check if Firebase is already initialized to avoid duplicate-app error
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
    } catch (e) {
      debugPrint('[Firebase Init] Error: $e');
    }

    // Enable Firestore offline persistence for better reliability on spotty connections
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings
          .CACHE_SIZE_UNLIMITED, // Allow unlimited cache for offline usage
    );

    tz.initializeTimeZones();

    // Start connectivity stream
    ConnectivityService.I.init();

    // Auto-update expired events on app startup (non-blocking failures)
    _performStartupCleanup();

    // Initialize NotificationService in background to not block startup
    // It will be fully ready by the time user logs in or reaches dashboard
    NotificationService().initialize().catchError((e) {
      debugPrint('Error initializing notifications: $e');
      // Non-critical error, don't crash on this
      return null;
    });

    runApp(const MyApp());
  }, (error, stack) async {
    // TODO: Forward to Crashlytics/Sentry
    debugPrint('[runZonedGuarded] Uncaught: $error');
  });
}

/// Perform background cleanup tasks on app startup
void _performStartupCleanup() async {
  try {
    final eventService = EventService();

    // Mark expired events as completed
    await eventService.updateExpiredEvents();

    // Optional: Archive events older than 30 days (uncomment if needed)
    // await eventService.archiveOldEvents(daysOld: 30);

    print('[Main] Startup cleanup completed successfully');
  } catch (e) {
    print('[Main] Error during startup cleanup: $e');
    // Don't block app startup on cleanup errors
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        return MaterialApp(
          title: 'UniHub',
          navigatorKey: NavigationService.navigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ThemeMode.system,
          initialRoute: '/splash',
          routes: {
            '/splash': (context) => const SplashScreen(),
            '/login': (context) => const LoginScreen(),
            '/register': (context) => const RegisterScreen(),
            '/dashboard': (context) => const DashboardScreen(),
            '/notes': (context) => const NotesScreen(),
          },
        );
      },
    );
  }
}
