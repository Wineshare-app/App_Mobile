import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/event_model.dart';

/// Refus d'une participation, avec sa raison — l'appelant choisit le message.
enum JoinFailure { full, notEnoughPoints, alreadyJoined, missing }

class EventRepository {
  final FirebaseFirestore _db;
  final FirebaseFunctions? _functions;
  EventRepository([FirebaseFirestore? db, this._functions]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection(FsCollections.events);
  DocumentReference<Map<String, dynamic>> _reservation(String uid, String eventId) =>
      _db.collection(FsCollections.users).doc(uid).collection(FsCollections.reservations).doc(eventId);

  /// Toute la collection (petite, comme les établissements) : recherche, filtres et tri
  /// se font côté client.
  Future<List<EventModel>> fetchAll() async => _parseAll((await _col.get()).docs);

  /// Même lecture, en temps réel : une modification faite dans l'app pro (date, inscrits…) arrive dans une
  /// liste déjà affichée, sans recharger l'onglet.
  Stream<List<EventModel>> watchAll() => _col.snapshots().map((s) => _parseAll(s.docs));

  static List<EventModel> _parseAll(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) => docs.map((d) {
        try {
          return EventModel.fromDoc(d);
        } catch (e) {
          debugPrint('event ${d.id} ignoré: $e');
          return null;
        }
      }).whereType<EventModel>().toList();

  Future<EventModel?> fetchById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists || doc.data() == null) return null;
    try {
      return EventModel.fromDoc(doc);
    } catch (e) {
      debugPrint('event $id illisible: $e');
      return null;
    }
  }

  /// Ids des événements auxquels l'utilisateur participe (même forme que `watchMyLikes`).
  Stream<Set<String>> watchMyReservations(String uid) => _db
      .collection(FsCollections.users)
      .doc(uid)
      .collection(FsCollections.reservations)
      .snapshots()
      .map((s) => s.docs.map((d) => d.id).toSet());

  /// Participation : une transaction qui vérifie les places ET le solde de points avant d'écrire.
  /// Renvoie `null` si c'est bon, sinon la raison du refus.
  /// Le débit des points et l'incrément du compteur de places sont écrits dans la même transaction
  /// que la réservation.
  Future<JoinFailure?> join({required String eventId, required String uid}) {
    final eventRef = _col.doc(eventId);
    final userRef = _db.collection(FsCollections.users).doc(uid);
    final reservationRef = _reservation(uid, eventId);
    return _db.runTransaction<JoinFailure?>((tx) async {
      final eventSnap = await tx.get(eventRef);
      final data = eventSnap.data();
      if (!eventSnap.exists || data == null) return JoinFailure.missing;
      if ((await tx.get(reservationRef)).exists) return JoinFailure.alreadyJoined;

      final event = EventModel.fromJson({...data, 'id': eventSnap.id});
      if (event.isFull) return JoinFailure.full;

      final cost = event.costsPoints ? event.vipCost : 0;
      var balance = 0;
      if (cost > 0) {
        final user = (await tx.get(userRef)).data();
        balance = ((user?['userData'] as Map?)?['vipPoints'] as num? ?? 0).toInt();
        if (balance < cost) return JoinFailure.notEnoughPoints;
      }

      tx.set(reservationRef, {
        'eventId': eventId,
        'vipCost': cost,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(eventRef, {'registeredCount': FieldValue.increment(1)});
      if (cost > 0) tx.set(userRef, {'userData': {'vipPoints': balance - cost}}, SetOptions(merge: true));
      return null;
    });
  }

  /// Désinscription : la fonction serveur `leaveEvent` rend les points et décrémente les inscrits dans une transaction.
  /// Lève une `FirebaseFunctionsException` : `failed-precondition` si l'évènement a commencé ou si l'on n'est pas inscrit.
  /// Appel serveur, non testé unitairement (comme `MediaStorage`) — vérifié sur device.
  Future<void> leave(String eventId) =>
      (_functions ?? FirebaseFunctions.instanceFor(region: 'europe-west9')).httpsCallable('leaveEvent').call({'eventId': eventId});
}
