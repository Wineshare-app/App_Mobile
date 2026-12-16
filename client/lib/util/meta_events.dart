import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

/// Évènements envoyés à Meta pour les campagnes publicitaires. L'ouverture de l'app et l'installation sont envoyées
/// par le SDK lui-même. La mesure ne doit jamais gêner un parcours : toute erreur (SDK non configuré, plateforme
/// sans plugin) est journalisée puis ignorée.
class MetaEvents {
  static final _sdk = FacebookAppEvents();

  static Future<void> registrationCompleted(String? method) => _safe(() => _sdk.logCompletedRegistration(registrationMethod: method));

  static Future<void> firstPost() => _safe(() => _sdk.logEvent(name: 'wineshare_first_post'));

  static Future<void> follow() => _safe(() => _sdk.logEvent(name: 'wineshare_follow'));

  /// À lire AVANT de publier. `wineCount` ne redescend jamais : un compte qui a supprimé toutes ses publications
  /// n'est pas compté une seconde fois. Fiche illisible → false.
  static Future<bool> isFirstPost(String uid, [FirebaseFirestore? db]) async {
    try {
      final doc = await (db ?? FirebaseFirestore.instance).collection(FsCollections.users).doc(uid).get();
      final data = doc.data()?['userData'] as Map<String, dynamic>?;
      return ((data?['postCount'] as num?) ?? 0) <= 0 && ((data?['wineCount'] as num?) ?? 0) <= 0;
    } catch (e) {
      debugPrint('Meta, première publication non vérifiée: $e');
      return false;
    }
  }

  static Future<void> _safe(Future<void> Function() send) async {
    try {
      await send();
    } catch (e) {
      debugPrint('évènement Meta non envoyé: $e');
    }
  }
}
