import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/repository/founder_repository.dart';

/// Point d'injection des tests : jamais le vrai Firestore.
final founderRepositoryProvider = Provider((_) => FounderRepository());

/// Le compte est-il fondateur ? EN DIRECT : le serveur pose `founder` sur la fiche, et la
/// fiche de `myEstablishmentProvider`, lue une fois, ne le verrait qu'à la relance de l'app. Échec FERMÉ : hors
/// connexion ou flux en erreur, `false` (journalisé), jamais un badge conservé sur un état qu'on ne peut plus confirmer.
/// Le badge est à vie : il reste vrai après l'expiration de l'abonnement.
final founderStatusProvider = StreamProvider.autoDispose<bool>((ref) {
  final uid = ref.watch(myUidProvider);
  if (uid == null) return Stream.value(false);
  // `transform` et non un générateur `async*` : libérer le provider annule alors l'écoute Firestore (un `await for` dans un
  // `async*` la laisserait ouverte jusqu'au prochain état de la fiche).
  return ref.watch(founderRepositoryProvider).watchIsFounder(uid).transform(
        StreamTransformer<bool, bool>.fromHandlers(handleError: (e, _, sink) {
          debugPrint('statut fondateur illisible: $e');
          sink.add(false);
        }),
      );
});
