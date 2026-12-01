import 'package:commun/commun.dart';
// import 'package:firebase_app_check/firebase_app_check.dart'; // App Check : voir excuteAfterFirebaseInitialized
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/config/notifications.config.dart';
import 'package:wineshare_pro/config/permission_config.dart';
import 'package:wineshare_pro/config/settings.config.dart';
import 'package:wineshare_pro/config/skeleton_config.dart';
import 'package:wineshare_pro/config/tchat.config.dart';
import 'package:skeleton/skeleton.dart';
// `PhoneIsSetGuard` n'est pas exporté par `skeleton.dart` (cf. app_router.dart).
import 'package:skeleton/guard/phone_is_set_guard.dart';

// import 'package:flutter/foundation.dart'; // App Check : kDebugMode
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permissionrequest/permissons_package.dart';

import 'config/maintenance_gate.dart';
import 'config/theme.dart';
import 'repository/premium_gateway.dart';
import 'routes/app_router.gr.dart';
import 'routes/kyb_guard.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Design portrait (375×812), comme l'app client.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.black,
      statusBarBrightness: Brightness.light, // set Status bar icon color in iOS
    ),
  );

  final appRouter = AppRouter(
    isNotConnectedGuard: IsNotConnectedGuard(),
    isConnectedGuard: IsConnectedGuard(),
    phoneIsSetGuard: PhoneIsSetGuard(),
    permissionGuard: PermissionGuard(),
    kybGuard: KybGuard(),
  );

  return await Application.launch(
    initModel(),
    appRouter,
    initTheme: initTheme,
    onInit: () async {
      // Charge app_config/metadata : CGVU de la feuille d'acceptation et
      // checklist de robustesse du mot de passe. Sans lui l'inscription bloque.
      await AppMetadataController.stockMetadataForApp();
      // RevenueCat : éteint sans clé (`--dart-define=RC_API_KEY_ANDROID` / `RC_API_KEY_IOS`). L'identité suit le
      // compte Firebase (connexion, session restaurée, déconnexion, suppression) : un seul abonnement au flux.
      final auth = FirebaseAuth.instance;
      await RevenueCatGateway.instance.configure(uid: auth.currentUser?.uid);
      syncPremiumIdentity(auth.authStateChanges().map((u) => u?.uid), RevenueCatGateway.instance);
      MaintenanceGate.start(appRouter);
    },
  );
}

AppModel initModel() {
  return AppModel(
    appTitle: "WineShare Pro",
    forceThemeMode: ThemeModeType.light,
    userConfig: UserConfig(
      fromJson: (Map<String, dynamic>? json, userType) {
        // UserAppData de commun est 100 % gamification particulier, mais tous ses
        // champs sont optionnels/défautés : il lit un userData pro sans jeter.
        return UserAppData.fromJson(json ?? {});
      },
    ),
    excuteAfterFirebaseInitialized: () async {
      // App Check (README, section App Check) : l'activation se place ici, juste après l'initialisation de
      // Firebase. Play Integrity sur Android et App Attest sur iOS en release, fournisseurs de debug en mode
      // debug. Elle demande la dépendance `firebase_app_check` 0.4.x (alignée sur `firebase_core` 4.x) et les
      // deux imports en commentaire en tête de fichier.
      // await FirebaseAppCheck.instance.activate(
      //   providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
      //   providerApple: kDebugMode ? const AppleDebugProvider() : const AppleAppAttestProvider(),
      // );
      await initMonitoring(
        analyticsEnabled: const bool.fromEnvironment('ANALYTICS_ENABLED'),
      );
    },
    firebase: const FirebaseConfig(
      enabled: true,
      clearUserSessionOnDebugMode: false,
    ),
    dependencies: DependenciesConfig(
      packages: {
        EventConfiguration.key: initNotificationPush(),
        PermissionConfig.key: initPermissionConfig(),
        KosmosSettingsConfig.key: initKosmosSettingsConfig(),
        SkeletonAppConfig.key: initSkeletonAppConfig(),
        TchatFrontEndConfig.key: initTchatFrontEndConfig(),
        TchatBackEndConfig.key: initTchatBackEndConfig(),
      },
    ),
  );
}
