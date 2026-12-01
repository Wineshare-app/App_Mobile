import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:wineshare/util/reward_dialog.dart';

/// `users/{uid}/rewards/{id}` : récompenses en points VIP, écrites par le serveur seul (rewards/award_reward.ts).
/// Hors de `FsCollections` : commun est figé (même motif que `kFriendships`).
const String kRewardsCollection = 'rewards';

/// Un jalon à annoncer par la modale p-069 / p-070. `balanceBefore` est le solde AVANT le gain.
class PendingReward {
  final DocumentReference<Map<String, dynamic>> ref;
  final RewardKind kind;
  final int count, points, balanceBefore;
  const PendingReward({required this.ref, required this.kind, required this.count, required this.points, required this.balanceBefore});
  String get id => ref.id;
}

class RewardRepository {
  final FirebaseFirestore _db;
  RewardRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Jalons pas encore annoncés (`shown == false`), en temps réel. Parrainage et dégustation sont écrits `shown: true`
  /// par le serveur (aucune maquette) ; un type inconnu est ignoré plutôt que de casser la file.
  Stream<List<PendingReward>> watchPending(String uid) =>
      _db.collection(FsCollections.users).doc(uid).collection(kRewardsCollection).where('shown', isEqualTo: false).snapshots().map((s) => [
            for (final d in s.docs)
              if (_kindOf(d.data()['kind']) case final kind?)
                PendingReward(ref: d.reference, kind: kind, count: _int(d.data()['count']), points: _int(d.data()['points']), balanceBefore: _int(d.data()['balanceBefore'])),
          ]);

  /// Seul champ que les règles laissent écrire au titulaire.
  Future<void> markShown(PendingReward reward) => reward.ref.update({'shown': true});

  static RewardKind? _kindOf(Object? v) => switch (v) {
        'establishments' => RewardKind.establishments,
        'glasses' => RewardKind.glasses,
        _ => null,
      };

  static int _int(Object? v) => v is num ? v.toInt() : 0;
}
