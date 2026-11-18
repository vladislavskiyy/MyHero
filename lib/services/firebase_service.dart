import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../firebase_runtime_config.dart';

/// AI setup is independent of local storage and must not block the workspace.
abstract final class FirebaseService {
  static Future<void>? _initialization;

  static Future<void> ensureInitialized() => _initialization ??= _initialize()
      .catchError((Object error, StackTrace stack) {
        _initialization = null;
        Error.throwWithStackTrace(error, stack);
      });

  static Future<void> _initialize() async {
    if (!kIsWeb && defaultTargetPlatform != TargetPlatform.android) return;
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    if (kIsWeb) {
      if (webRecaptchaEnterpriseSiteKey.isNotEmpty) {
        await FirebaseAppCheck.instance.activate(
          providerWeb: ReCaptchaEnterpriseProvider(
            webRecaptchaEnterpriseSiteKey,
          ),
        );
      }
    } else {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    }
  }
}
