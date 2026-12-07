import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';

/// Lecture du nombre de fiches fondateur et du statut fondateur d'un compte (les règles laissent lire `establishments`
/// à tous).
class FounderRepository {
  final FirebaseFirestore _db;
  FounderRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Fiches `founder == true`, par agrégat `count()` : aucune fiche n'est téléchargée. Une réponse sans nombre est
  /// une erreur, jamais zéro : l'appelant ferme l'offre plutôt que de la croire ouverte.
  Future<int> count() async {
    final snap = await _db.collection(FsCollections.establishments).where('founder', isEqualTo: true).count().get();
    return snap.count ?? (throw StateError('comptage des fondateurs indisponible'));
  }

  /// En direct : vrai dès qu'une fiche du compte [uid] porte `founder == true` (posé par le serveur après l'achat).
  /// Même requête que `byOwner` mais en flux : la fiche lue une fois n'aurait pas le badge avant la prochaine relance.
  Stream<bool> watchIsFounder(String uid) => _db
      .collection(FsCollections.establishments)
      .where('ownerUid', isEqualTo: uid)
      .snapshots()
      .map((snap) => snap.docs.any((doc) => doc.data()['founder'] == true));

  /// En direct : vrai tant qu'une fiche du compte [uid] porte `premium == true` (posé et retiré par le serveur selon
  /// l'abonnement souscrit sur le site).
  Stream<bool> watchIsPremium(String uid) => _db
      .collection(FsCollections.establishments)
      .where('ownerUid', isEqualTo: uid)
      .snapshots()
      .map((snap) => snap.docs.any((doc) => doc.data()['premium'] == true));
}
