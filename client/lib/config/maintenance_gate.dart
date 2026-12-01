import 'package:auto_route/auto_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';

import '../routes/app_router.gr.dart';

/// Écoute en temps réel `app_config/metadata.maintenance` et bascule toute
/// l'application sur [MaintenanceRoute] quand le flag passe à `true`
/// (même app déjà ouverte). Retour à la route initiale quand il repasse à
/// `false`.
///
/// Le flag est posé par la cloud function `onBudgetAlert` (coupe-circuit
/// budget) avant le détachement de la facturation — Firestore reste lisible
/// en plan Spark, donc cet écran s'affiche même app « coupée ».
class MaintenanceGate {
  MaintenanceGate._();

  static bool _inMaintenance = false;

  static void start(StackRouter router) {
    FirebaseFirestore.instance
        .collection("app_config")
        .doc("metadata")
        .snapshots()
        .listen((doc) {
      final active = (doc.data()?["maintenance"] ?? false) == true;
      if (active == _inMaintenance) return;
      _inMaintenance = active;
      _navigate(
        router,
        active
            ? [const MaintenanceRoute()]
            : [const MaybeLoggedUserAppCoreRoute()],
      );
    });
  }

  /// Au premier événement, le routeur peut ne pas encore être monté
  /// (le listener démarre dans `onInit`, avant `runApp`).
  static void _navigate(StackRouter router, List<PageRouteInfo> stack) {
    if (router.navigatorKey.currentContext == null) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => router.replaceAll(stack));
    } else {
      router.replaceAll(stack);
    }
  }
}
