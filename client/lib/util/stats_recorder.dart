import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:wineshare/config/skeleton_config.dart' show kCloudRegion;

/// Métriques émises par l'app client. Noms EXACTS attendus par le callable `recordStat`
/// (`WineShare-server/functions/src/stats/stats_keys.ts`). Les likes et les commentaires sont
/// comptés par des triggers serveur, jamais d'ici.
enum StatMetric { profileView, click, eventView, promoView, directions }

typedef StatCall = Future<void> Function(Map<String, Object?> payload);

/// Mesure d'audience des établissements (spec statistiques pro §5) : tir-et-oublie, une fois par
/// session d'app et par cible. Une erreur est journalisée et ne remonte jamais : la mesure ne doit
/// pas gêner l'utilisateur.
class StatsRecorder {
  final StatCall _call;
  final Set<String> _sent = {};

  /// `call` injectable pour les tests. Par défaut le callable, résolu au PREMIER envoi seulement :
  /// les tests widget n'initialisent pas Firebase.
  StatsRecorder([StatCall? call]) : _call = call ?? _callable;

  static Future<void> _callable(Map<String, Object?> payload) async {
    await FirebaseFunctions.instanceFor(region: kCloudRegion).httpsCallable('recordStat').call(payload);
  }

  // Dédoublonnage en mémoire, le temps de la session : une vue par cible et par lancement.
  void record(StatMetric metric, String targetId) {
    if (targetId.isEmpty) return;
    final key = '${metric.name}:$targetId';
    if (!_sent.add(key)) return;
    unawaited(_send(key, {'metric': metric.name, 'targetId': targetId}));
  }

  Future<void> _send(String key, Map<String, Object?> payload) async {
    try {
      await _call(payload);
    } catch (e) {
      _sent.remove(key); // retentée à la prochaine occurrence
      debugPrint('stats : ${payload['metric']} ${payload['targetId']} non enregistrée : $e');
    }
  }
}

final statsRecorderProvider = Provider((_) => StatsRecorder());
