import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// App Check for the after-secure version.
///
/// Nothing secret lives in the code. Pass values at build time:
///   --dart-define=RECAPTCHA_ENTERPRISE_SITE_KEY=...   (web, Fraud Defense)
///   --dart-define=RECAPTCHA_V3_SITE_KEY=...           (web, reCAPTCHA v3)
///   --dart-define=APP_CHECK_DEBUG_TOKEN=...           (emulator, CI, laptop)
///   --dart-define=APP_CHECK_OFF=true                  (public demo web
///                                                      without a site key)
/// Site keys are public. Never ship a debug token in a public web build.
/// Without a site key, web falls back to the debug provider; the JS SDK then
/// prints a debug token in the browser console to register in the console.
abstract final class AppCheckSetup {
  static const _siteKey = String.fromEnvironment(
    'RECAPTCHA_ENTERPRISE_SITE_KEY',
  );
  static const _v3SiteKey = String.fromEnvironment('RECAPTCHA_V3_SITE_KEY');

  /// Build flag for a public web demo with no attestation provider: an
  /// unregistered debug token would only get every request refused.
  static const disabled = bool.fromEnvironment('APP_CHECK_OFF');
  static const _debugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');

  static Future<void>? _activation;

  /// True once [activate] has been called in this session. App Check cannot
  /// be switched off again without restarting the app.
  static bool get isActive => _activation != null;

  /// Activates once; later calls return the same future.
  static Future<void> activate() => _activation ??= _activate();

  static Future<void> _activate() async {
    final debugToken = _debugToken.isEmpty ? null : _debugToken;
    final WebProvider web = _siteKey.isNotEmpty
        ? ReCaptchaEnterpriseProvider(_siteKey)
        : _v3SiteKey.isNotEmpty
        ? ReCaptchaV3Provider(_v3SiteKey)
        : WebDebugProvider(debugToken: debugToken);
    final AndroidAppCheckProvider android = (debugToken != null || kDebugMode)
        ? AndroidDebugProvider(debugToken: debugToken)
        : const AndroidPlayIntegrityProvider();
    try {
      await FirebaseAppCheck.instance.activate(
        providerWeb: web,
        providerAndroid: android,
      );
    } catch (e) {
      debugPrint('App Check activation failed: $e');
    }
  }
}
