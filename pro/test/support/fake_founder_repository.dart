import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:wineshare_pro/repository/founder_repository.dart';

/// Comptage et statut fondateur des tests : le comptage répond [founders], ou échoue quand il est nul ; le statut du
/// compte démarre à [isFounder] et bouge avec [setFounder] / [failStatus], comme le serveur qui pose `founder` sur la
/// fiche. Jamais le vrai Firestore.
class FakeFounderRepository extends FounderRepository {
  final int? founders;
  bool _isFounder;
  final _watchers = <MultiStreamController<bool>>[];

  /// Comptes dont le flux ne répond pas encore (Firestore lent) : aucun premier état tant qu'on ne le leur envoie pas.
  final silent = <String>{};

  /// Écouteurs du statut encore ouverts : doit retomber à 0 quand le provider est libéré (pas d'écoute orpheline).
  int get watcherCount => _watchers.length;

  FakeFounderRepository(this.founders, {bool isFounder = false})
      : _isFounder = isFounder,
        super(FakeFirebaseFirestore());

  /// Le serveur pose (ou retire) `founder` : tous les écouteurs de [watchIsFounder] le reçoivent.
  void setFounder(bool value) {
    _isFounder = value;
    for (final w in [..._watchers]) {
      w.add(value);
    }
  }

  /// Le flux du statut tombe en erreur (Firestore injoignable, droits retirés).
  void failStatus(Object error) {
    for (final w in [..._watchers]) {
      w.addError(error);
    }
  }

  @override
  Future<int> count() async => founders ?? (throw StateError('Firestore injoignable'));

  @override
  Stream<bool> watchIsFounder(String uid) => Stream.multi((out) {
        if (!silent.contains(uid)) out.add(_isFounder);
        _watchers.add(out);
        out.onCancel = () => _watchers.remove(out);
      });
}
