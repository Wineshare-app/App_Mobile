import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/establishment_model.dart';
import '../models/promotion_model.dart';
import '../utils/geo.dart';

/// Seuls champs qu'un professionnel peut écrire sur sa fiche.
/// `partner`, `rating`, `reviewsCount` en sont exclus : ce sont des agrégats serveur (`onWritePostRating`, calculés
/// depuis les publications) qu'une écriture de fiche remettrait à zéro. `openUntil` non plus : il se
/// périme chaque jour, l'horaire se calcule depuis `openingHours`.
/// `location` (map `{lat, lng}`, forme du seed) est écrite par l'app pro après géocodage de `address` ; elle
/// n'est envoyée que localisée : une adresse non localisée omet le champ et laisse la position du seed intacte.
/// `lat`/`lng` à plat restent refusés.
const _kWritableFields = {
  'name', 'nameNormalized', 'type', 'description', 'tags',
  'address', 'location', 'postalCode', 'city', 'region', 'department', 'country',
  'images', 'logoUrl', 'openingHours', 'contactEmail', 'contactPhone', 'visible',
};

class EstablishmentRepository {
  final FirebaseFirestore _db;
  EstablishmentRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FsCollections.establishments);

  /// Fiche établissement (U4.5). `null` si le document n'existe pas ou est illisible.
  Future<EstablishmentModel?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    try {
      return EstablishmentModel.fromDoc(doc);
    } catch (e) {
      debugPrint('establishment $id illisible: $e');
      return null;
    }
  }

  /// Offre en cours de l'établissement (carte « Information » de la fiche) ; `null` s'il n'y en a pas.
  /// « En cours » = [PromotionModel.isActiveAt] [now] : l'app pro écrit les dates de ses promotions, une offre expirée
  /// ou pas encore commencée ne s'affiche donc pas ; un document du seed, sans date, est toujours en cours. Une seule
  /// offre est affichée : celle qui finit le plus tôt (sans fin en dernier).
  Future<PromotionModel?> promotionFor(String establishmentId, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    final snap = await _db.collection(FsCollections.promotions).where('establishmentId', isEqualTo: establishmentId).get();
    final active = <PromotionModel>[];
    for (final d in snap.docs) {
      try {
        final p = PromotionModel.fromDoc(d);
        if (p.isActiveAt(t)) active.add(p);
      } catch (e) {
        debugPrint('promotion ${d.id} ignorée: $e');
      }
    }
    if (active.isEmpty) return null;
    final never = DateTime(9999);
    active.sort((a, b) => (a.validUntil ?? never).compareTo(b.validUntil ?? never));
    return active.first;
  }

  /// Toute la collection (petite).
  Future<List<EstablishmentModel>> fetchAll() async {
    final snap = await _col.get();
    return snap.docs.map((d) {
      try {
        return EstablishmentModel.fromDoc(d);
      } catch (e) {
        debugPrint('establishment ${d.id} ignoré: $e');
        return null;
      }
    }).whereType<EstablishmentModel>().toList();
  }

  /// Le plus proche à ≤ [maxMeters] (spec : 200 m), avec sa distance ; null sinon.
  (EstablishmentModel, double)? nearest(List<EstablishmentModel> all, {required double lat, required double lng, double maxMeters = 200}) {
    (EstablishmentModel, double)? best;
    for (final e in all) {
      if (e.lat == null || e.lng == null) continue;
      final d = distanceMeters(lat, lng, e.lat!, e.lng!);
      if (d <= maxMeters && (best == null || d < best.$2)) best = (e, d);
    }
    return best;
  }

  /// La fiche du professionnel connecté (une seule par compte) ; `null` s'il n'en a pas encore.
  Future<EstablishmentModel?> byOwner(String uid) async {
    final snap = await _col.where('ownerUid', isEqualTo: uid).limit(1).get();
    if (snap.docs.isEmpty) return null;
    try {
      return EstablishmentModel.fromDoc(snap.docs.first);
    } catch (e) {
      debugPrint('establishment ${snap.docs.first.id} illisible: $e');
      return null;
    }
  }

  /// Garde unique des écritures : les clés ET le type des valeurs.
  /// Un élément non-String dans `images` ou `tags` fait lever le cast à la relecture, donc rend `null`
  /// à `fetchById` et **retire silencieusement le document de `fetchAll`** — l'établissement disparaît
  /// du sélecteur de publication et de la détection ≤ 200 m côté client.
  void _assertWritable(Map<String, dynamic> fields) {
    assert(fields.keys.every(_kWritableFields.contains), 'champ non inscriptible: ${fields.keys.where((k) => !_kWritableFields.contains(k))}');
    assert(fields['images'] is! List || (fields['images'] as List).every((e) => e is String), 'images[] doit rester un tableau de String');
    assert(fields['tags'] is! List || (fields['tags'] as List).every((e) => e is String), 'tags[] doit rester un tableau de String');
  }

  /// Crée la fiche et rend son id. `ownerUid` n'est écrit qu'ici, jamais modifiable ensuite.
  Future<String> create(Map<String, dynamic> fields, {required String ownerUid}) async {
    _assertWritable(fields);
    final doc = await _col.add({...fields, 'ownerUid': ownerUid, 'createdAt': FieldValue.serverTimestamp(), 'updatedAt': FieldValue.serverTimestamp()});
    return doc.id;
  }

  /// Écriture par champs explicites. Jamais de modèle entier : `toJson()` émet `partner/rating/reviewsCount`
  /// à leur valeur par défaut et les écraserait même en `merge: true`.
  Future<void> updateFields(String id, Map<String, dynamic> fields) {
    _assertWritable(fields);
    return _col.doc(id).update({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }
}
