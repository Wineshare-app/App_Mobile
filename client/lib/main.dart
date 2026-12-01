import 'package:commun/commun.dart';
// import 'package:firebase_app_check/firebase_app_check.dart'; // App Check : voir excuteAfterFirebaseInitialized
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/config/notifications.config.dart';
import 'package:wineshare/config/permission_config.dart';
import 'package:wineshare/config/settings.config.dart';
import 'package:wineshare/config/skeleton_config.dart';
import 'package:wineshare/config/tchat.config.dart';
import 'package:skeleton/skeleton.dart';

// import 'package:flutter/foundation.dart'; // App Check : kDebugMode
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permissionrequest/permissons_package.dart';

import 'config/maintenance_gate.dart';
import 'config/theme.dart';
import 'routes/app_router.gr.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  // Design portrait (375×812) ; WsMediaViewer déverrouille le paysage pour la vidéo et restaure le portrait à la fermeture.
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
  );

  return await Application.launch(
    initModel(),
    appRouter,
    initTheme: initTheme,
    onInit: () async {
      MaintenanceGate.start(appRouter);
    },
  );
}

AppModel initModel() {
  return AppModel(
    appTitle: "WineShare",
    forceThemeMode: ThemeModeType.light,
    userConfig: UserConfig(
      fromJson: (Map<String, dynamic>? json, userType) {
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
