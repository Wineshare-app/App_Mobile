import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';

/// Sous-collection des compteurs, écrite par le serveur seul (callable `recordStat`, triggers).
/// Constante locale : `FsCollections` vit dans commun, que ce lot ne touche pas.
const String kStatsCollection = 'stats';

/// Lecture des compteurs d'audience d'un établissement (spec statistiques pro §6.3).
class StatsRepository {
  final FirebaseFirestore _db;
  StatsRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Documents dont l'identifiant est compris entre `from` et `to` inclus, en temps réel.
  /// Plage sur l'identifiant seul, sans autre filtre : aucun index composite nécessaire.
  Stream<Map<String, Map<String, int>>> watchRange(String estId, {required String from, required String to}) => _db
      .collection(FsCollections.establishments)
      .doc(estId)
      .collection(kStatsCollection)
      .where(FieldPath.documentId, isGreaterThanOrEqualTo: from)
      .where(FieldPath.documentId, isLessThanOrEqualTo: to)
      .snapshots()
      .map((snap) => {for (final d in snap.docs) d.id: _counters(d.data())});

  /// Garde les seuls compteurs : `date` (chaîne informative) et tout champ non numérique sont ignorés.
  static Map<String, int> _counters(Map<String, dynamic> data) => {
        for (final e in data.entries)
          if (e.value is num) e.key: (e.value as num).toInt(),
      };
}
