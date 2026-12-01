import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Pose les deux gestionnaires d'erreurs globaux : erreurs du framework
/// (`FlutterError.onError`) et erreurs asynchrones non rattrapées
/// (`PlatformDispatcher.onError`, qui rend `true` : l'erreur est prise en charge).
void installCrashHandlers({
  required void Function(FlutterErrorDetails) recordFlutterError,
  required void Function(Object error, StackTrace stack) recordFatalError,
}) {
  FlutterError.onError = recordFlutterError;
  PlatformDispatcher.instance.onError = (error, stack) {
    recordFatalError(error, stack);
    return true;
  };
}

/// À appeler après l'initialisation de Firebase. Sans web. Crashlytics est
/// coupé en debug ; Analytics est coupé par les manifestes natifs et n'est
/// réactivé que si [analyticsEnabled] (`--dart-define=ANALYTICS_ENABLED=true`).
/// Non testé : trois appels de plateforme, aucune logique.
Future<void> initMonitoring({required bool analyticsEnabled}) async {
  if (kIsWeb) return;
  await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
    !kDebugMode,
  );
  // Erreur du framework : NON fatale. En release, l'app continue (widget d'erreur) et une image réseau qui échoue passe
  // aussi par ici : la compter comme un plantage fausserait le taux de sessions sans plantage. L'erreur asynchrone non
  // rattrapée, elle, reste fatale.
  installCrashHandlers(
    recordFlutterError: FirebaseCrashlytics.instance.recordFlutterError,
    recordFatalError: (error, stack) =>
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true),
  );
  if (analyticsEnabled) {
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
  }
}
