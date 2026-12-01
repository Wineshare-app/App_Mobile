import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';

/// Seuls champs qu'un professionnel peut écrire sur un évènement.
/// `registeredCount` en est exclu : c'est le compteur d'inscrits, écrit par les clients à la
/// réservation. `_$EventModelToJson` l'émet à 0, donc un `set(toJson())` — même en `merge: true` —
/// le remettrait à zéro et fausserait `seatsLeft` et `isFull` pour tout le monde (même sinistre que
/// `rating`/`reviewsCount` sur `establishments`). `establishmentId` non plus : il n'est écrit qu'à la
/// création, sinon un évènement changerait de propriétaire. `id` non plus : c'est l'id du document.
const _kWritableFields = {'title', 'description', 'image', 'startAt', 'endAt', 'capacity', 'category', 'paidOnSite', 'onSitePrice', 'registrationUrl'};

/// Écritures de `events/{id}` côté pro. Aucune méthode n'accepte un `EventModel` entier :
/// **jamais de `set`**, uniquement `add` à la création et `update` par champs explicites ensuite.
class EventProRepository {
  final FirebaseFirestore _db;
  EventProRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FsCollections.events);

  /// Les évènements de l'établissement, du plus proche au plus lointain, **en direct** : `registeredCount`
  /// est écrit par les clients à chaque réservation, pendant que le pro a l'écran ouvert. Une lecture
  /// unique figeait le compteur à sa valeur du chargement (« 0 / 5 inscrits » avec 1 inscrit en base).
  /// Tri côté client : `where` + `orderBy` sur deux champs différents exigerait un index composite
  /// qu'aucun `firestore.indexes.json` n'est versionné pour créer.
  Stream<List<EventModel>> watchForEstablishment(String establishmentId) =>
      _col.where('establishmentId', isEqualTo: establishmentId).snapshots().map((snap) {
        final events = snap.docs
            .map((d) {
              try {
                return EventModel.fromDoc(d);
              } catch (e) {
                debugPrint('event ${d.id} ignoré: $e');
                return null;
              }
            })
            .whereType<EventModel>()
            .toList();
        events.sort((a, b) => (a.startAt ?? DateTime(0)).compareTo(b.startAt ?? DateTime(0)));
        return events;
      });

  /// Crée l'évènement et rend son id. Seuls endroits où l'on écrit `establishmentId`, `registeredCount`
  /// et les champs dénormalisés que l'app client affiche (lieu, badge, prix), comme les documents du seed.
  Future<String> create(Map<String, dynamic> fields, {required EstablishmentModel establishment}) async {
    _assertWritable(fields);
    final doc = await _col.add({
      ...fields,
      'establishmentId': establishment.id,
      'establishmentName': establishment.name,
      'city': establishment.city,
      'address': establishment.address,
      'partner': establishment.partner,
      // Un évènement pro ne coûte pas de points VIP (ceux-ci restent aux évènements partenaires du CMS) ;
      // le prix payé sur place est dans `paidOnSite` / `onSitePrice`.
      'free': true,
      'vipCost': 0,
      'registeredCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  /// Modification par champs explicites, après vérification que l'évènement appartient au compte.
  Future<void> updateFields(String id, Map<String, dynamic> fields, {required String establishmentId}) async {
    _assertWritable(fields);
    await _assertOwned(id, establishmentId);
    await _col.doc(id).update({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Suppression du document seul : le trigger serveur `onDeleteEvent` retire ensuite les
  /// `users/{uid}/reservations/{id}`, recrédite les points VIP et notifie les inscrits.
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
  /// ou de supprimer l'évènement d'un concurrent. Une lecture avant chaque écriture, assumée.
  Future<void> _assertOwned(String id, String establishmentId) async {
    final owner = (await _col.doc(id).get()).data()?['establishmentId'];
    if (owner != establishmentId) {
      throw StateError('event $id: establishmentId $owner ≠ $establishmentId');
    }
  }
}
