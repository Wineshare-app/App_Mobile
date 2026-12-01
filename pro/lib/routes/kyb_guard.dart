import 'package:auto_route/auto_route.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';

/// Dernière garde de la route `app` : seul un dossier KYB `APPROVED` laisse passer. Sinon (aucun dossier,
/// `PENDING`, `REJECTED`, lecture impossible) : page racine `kyb`.
///
/// Le dépôt est créé à l'appel : la garde est construite dans `main()`, avant l'initialisation de Firebase.
class KybGuard extends AutoRouteGuard {
  final KybRepository? _repository;
  final String? Function() _currentUid;

  /// Les deux paramètres servent aux tests ; l'app construit `KybGuard()`.
  KybGuard({KybRepository? repository, String? Function()? currentUid})
      : _repository = repository,
        _currentUid = currentUid ?? (() => FirebaseAuth.instance.currentUser?.uid);

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) async {
    if (await _isApproved()) {
      resolver.next(true);
    } else {
      router.replaceNamed('kyb');
    }
  }

  Future<bool> _isApproved() async {
    try {
      final uid = _currentUid();
      if (uid == null) return false;
      final repository = _repository ?? KybRepository(FirebaseFirestore.instance, MediaStorage());
      return (await repository.fetch(uid))?.status == KybStatus.approved;
    } catch (_) {
      // Lecture impossible = pas approuvé. Rien n'est journalisé : l'erreur pourrait porter le chemin d'une pièce.
      return false;
    }
  }
}
