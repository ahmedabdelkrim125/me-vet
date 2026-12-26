import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:device_preview/device_preview.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/di/service_locator.dart';
import 'core/monitoring/error_reporter.dart';
import 'core/network/cached_http_client.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/storage/secure_local_storage.dart';
import 'core/theme/theme_controller.dart';
import 'me_vet_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  final dsn = dotenv.env['SENTRY_DSN'] ?? '';
  if (dsn.isEmpty) {
    await _bootstrap();
    return;
  }

  await SentryFlutter.init(
    (options) {
      options.dsn = dsn;
      options.environment = kReleaseMode ? 'production' : 'development';
      options.sendDefaultPii = false;
    },
    appRunner: _bootstrap,
  );
}

Future<void> _bootstrap() async {
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await ThemeController.instance.initialize();

  await Supabase.initialize(
    httpClient: CachedHttpClient.instance,
    url: dotenv.env['SUPABASE_URL'] ?? '',
    publishableKey: dotenv.env['SUPABASE_PUBLISHABLE_KEY'] ?? '',
    authOptions: FlutterAuthClientOptions(
      autoRefreshToken: true,
      localStorage: SecureLocalStorage(),
    ),
  );

  Supabase.instance.client.auth.onAuthStateChange.listen(
    (state) {
      debugPrint(
        '[Auth] event=${state.event.name}'
        '${state.signOutReason != null ? ' reason=${state.signOutReason!.name}' : ''}',
      );
      if (state.event == AuthChangeEvent.signedIn ||
          state.event == AuthChangeEvent.signedOut) {
        CachedHttpClient.instance.clear();
      }
      ErrorReporter.setUser(state.session?.user.id);
    },
    onError: (Object error) {
      if (error is AuthException) {
        debugPrint('[Auth] error code=${error.code} '
            'status=${error.statusCode} message=${error.message}');
      } else {
        debugPrint('[Auth] error: $error');
      }
    },
  );

  setupServiceLocator();

  try {
    await Firebase.initializeApp();
    debugPrint('[Push] Firebase.initializeApp() نجح');
  } catch (e, stack) {
    debugPrint('[Push] Firebase.initializeApp() فشل: $e');
    debugPrint('[Push] Stack trace: $stack');
    ErrorReporter.report(e, stack);
  }

  FirebaseMessaging.onBackgroundMessage(
      PushNotificationService.firebaseBackgroundHandler);
  await PushNotificationService.instance.initializeLocalNotifications();

  const enableDevicePreview = bool.fromEnvironment('ENABLE_DEVICE_PREVIEW');
  runApp(
    DevicePreview(
      enabled: enableDevicePreview && !kReleaseMode,
      builder: (_) => const MevetApp(),
    ),
  );
}
