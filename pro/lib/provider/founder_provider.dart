import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare_pro/provider/notification_provider.dart' show myUidProvider;
import 'package:wineshare_pro/repository/founder_repository.dart';

/// Places de la formule Fondateur (FOUNDER_SEATS) : les 50 premiers établissements.
const int kFounderSeats = 50;

/// La formule Fondateur dure jusqu'au 31 décembre 2026 INCLUS : ce 1er janvier 2027 (date locale) est la première
/// heure où elle est fermée.
final DateTime kFounderOfferEnd = DateTime(2027);

/// Point d'injection des tests : jamais le vrai Firestore.
final founderRepositoryProvider = Provider((_) => FounderRepository());

/// « Maintenant » injectable : les tests figent la date.
final founderClockProvider = Provider<DateTime Function()>((_) => DateTime.now);

/// Le compte est-il fondateur ? EN DIRECT : le serveur pose `founder` sur la fiche quelques secondes après l'achat, et la
/// fiche de `myEstablishmentProvider`, lue une fois, ne le verrait qu'à la relance de l'app. Échec FERMÉ : hors
/// connexion ou flux en erreur, `false` (journalisé), jamais un badge conservé sur un état qu'on ne peut plus confirmer.
/// Reste vrai après l'expiration de l'abonnement : le badge est à vie.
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

/// Fiches fondateur existantes. Une erreur reste une erreur (voir [founderOpenProvider]).
final founderCountProvider = FutureProvider.autoDispose<int>((ref) => ref.watch(founderRepositoryProvider).count());

/// Reste-t-il une place pour ce compte ? Avant le 1er janvier 2027, compte pas déjà fondateur (statut en direct : la
/// carte disparaît dès que le serveur pose `founder` après l'achat), moins de
/// [kFounderSeats] fiches fondateur. Échec FERMÉ : comptage en échec ou pas encore revenu = fermée. La date et le
/// compte sont testés d'abord, pour ne pas interroger Firestore quand la réponse est déjà non.
/// La disponibilité du package `$rc_custom_founder` se vérifie à part, sur l'offre du store.
final founderOpenProvider = Provider.autoDispose<bool>((ref) {
  if (!ref.watch(founderClockProvider)().isBefore(kFounderOfferEnd) || ref.watch(founderStatusProvider).maybeWhen(data: (founder) => founder, orElse: () => false)) return false;
  return (ref.watch(founderCountProvider).valueOrNull ?? kFounderSeats) < kFounderSeats;
});
