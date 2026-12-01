import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';

import '../model/pro_promotion.dart';

/// Seuls champs qu'un professionnel peut écrire sur une promotion — exactement ceux de
/// `ProPromotion.toFields()`, `badge` et `validityLabel` dérivés compris.
/// En sont exclus : `id` (id du document) ; `establishmentId`, écrit à la seule création, sinon une
/// promotion changerait de propriétaire ; `establishmentName` et `city`, présents en base dans les
/// documents du seed mais absents du modèle de `commun` — un `set(toJson())` les effacerait, et avec
/// eux `validUntil`, donc la ligne de validité de la fiche client.
const _kWritableFields = {
  'title',
  'description',
  'image',
  'startAt',
  'validUntil',
  'discountType',
  'discountValue',
  'minPurchase',
  'badge',
  'validityLabel',
};

/// Écritures de `promotions/{id}` côté pro. Aucune méthode n'accepte un modèle entier :
/// **jamais de `set`**, uniquement `add` à la création et `update` par champs explicites ensuite.
class PromotionProRepository {
  final FirebaseFirestore _db;
  PromotionProRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FsCollections.promotions);

  /// Les promotions de l'établissement, celle qui expire le plus tôt d'abord.
  /// Tri côté client obligatoire : un `orderBy('startAt')` **retirerait les documents du seed**,
  /// qui ne portent pas ce champ, et un `where` + `orderBy` sur deux champs exigerait un index
  /// composite qu'aucun `firestore.indexes.json` n'est versionné pour créer.
  Future<List<ProPromotion>> forEstablishment(String establishmentId) async {
    final snap = await _col.where('establishmentId', isEqualTo: establishmentId).get();
    final promotions = snap.docs
        .map((d) {
          try {
            return ProPromotion.fromDoc(d);
          } catch (e) {
            debugPrint('promotion ${d.id} ignorée: $e');
            return null;
          }
        })
        .whereType<ProPromotion>()
        .toList();
    promotions.sort((a, b) => (a.validUntil ?? DateTime(9999)).compareTo(b.validUntil ?? DateTime(9999)));
    return promotions;
  }

  /// Crée la promotion et rend son id. `establishmentId` n'est écrit qu'ici.
  Future<String> create(Map<String, dynamic> fields, {required String establishmentId}) async {
    _assertWritable(fields);
    final doc = await _col.add({
      ...fields,
      'establishmentId': establishmentId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Modification par champs explicites, après vérification que la promotion appartient au compte.
  Future<void> updateFields(String id, Map<String, dynamic> fields, {required String establishmentId}) async {
    _assertWritable(fields);
    await _assertOwned(id, establishmentId);
    await _col.doc(id).update({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Suppression sèche : le document disparaît, sans notification (dette consignée au plan).
  Future<void> delete(String id, {required String establishmentId}) async {
    await _assertOwned(id, establishmentId);
    await _col.doc(id).delete();
  }

  /// Garde unique des écritures : la liste blanche des clés.
  void _assertWritable(Map<String, dynamic> fields) {
    assert(fields.keys.every(_kWritableFields.contains),
        'champ non inscriptible: ${fields.keys.where((k) => !_kWritableFields.contains(k))}');
  }

  /// Aucune règle Firestore n'est versionnée : rien côté serveur n'empêche un compte de modifier
  /// ou de supprimer la promotion d'un concurrent. Une lecture avant chaque écriture, assumée.
  Future<void> _assertOwned(String id, String establishmentId) async {
    final owner = (await _col.doc(id).get()).data()?['establishmentId'];
    if (owner != establishmentId) {
      throw StateError('promotion $id: establishmentId $owner ≠ $establishmentId');
    }
  }
}
