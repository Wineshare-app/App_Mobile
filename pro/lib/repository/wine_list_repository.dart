import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:flutter/foundation.dart';

import '../model/wine_entry.dart';

/// Seuls champs qu'un professionnel écrit sur une entrée de carte. `wineId` n'est écrit qu'à la création
/// (sinon l'entrée changerait de vin), `createdAt`/`updatedAt` par le repository.
const _kWritableFields = {'name', 'region', 'appellation', 'country', 'glassPrice', 'bottlePrice', 'image', 'rank'};

const kWineImportCommitTimeout = Duration(seconds: 20);

/// L'import s'est arrêté en route : [done] vins sont déjà sur la carte.
class WineImportInterrupted implements Exception {
  final int done;
  final Object cause;
  const WineImportInterrupted(this.done, this.cause);

  @override
  String toString() => 'WineImportInterrupted(done: $done, cause: $cause)';
}

/// Carte des vins d'un établissement (spec carte des vins §2) : `establishments/{estId}/wineList`, et
/// synchronisation du catalogue `wines` (`establishmentIds`), dont la publication client se sert pour
/// proposer en premier les vins du lieu. Jamais de `set()` sur une entrée existante.
class WineListRepository {
  final FirebaseFirestore _db;
  WineListRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _col(String estId) =>
      _db.collection(FsCollections.establishments).doc(estId).collection(kWineListCollection);
  CollectionReference<Map<String, dynamic>> get _wines => _db.collection(FsCollections.wines);

  List<WineEntry> _parse(QuerySnapshot<Map<String, dynamic>> snap) => snap.docs.map((d) {
        try {
          return WineEntry.fromDoc(d);
        } catch (e) {
          debugPrint('entrée de carte ${d.id} ignorée: $e');
          return null;
        }
      }).whereType<WineEntry>().toList();

  /// La carte, dans l'ordre choisi par le pro, en temps réel.
  Stream<List<WineEntry>> watch(String estId) => _col(estId).orderBy('rank').snapshots().map(_parse);

  Future<List<WineEntry>> list(String estId) async => _parse(await _col(estId).orderBy('rank').get());

  /// Ajoute un vin en FIN de carte. `wineId` = vin du catalogue choisi en suggestion ; `null` = vin
  /// inconnu, créé au catalogue sans prix (les prix appartiennent à la carte).
  Future<String> create(Map<String, dynamic> fields, {required String establishmentId, String? wineId}) async {
    _assertWritable(fields);
    final last = await _col(establishmentId).orderBy('rank', descending: true).limit(1).get();
    final rank = last.docs.isEmpty ? 0 : ((last.docs.first.data()['rank'] as num?)?.toInt() ?? 0) + 1;
    final batch = _db.batch();
    final entry = _stageCreate(batch, fields, establishmentId, rank, wineId);
    await batch.commit();
    return entry.id;
  }

  /// Ajoute plusieurs vins inconnus en fin de carte (import CSV), dans l'ordre. [onProgress] reçoit le nombre de vins
  /// écrits après chaque commit ; un échec lève [WineImportInterrupted] avec ce nombre, les précédents restent écrits.
  // Un commit par vin : même forme d'écriture que le formulaire, qui respecte le plafond d'appels get/exists des
  // règles Firestore par batch. Chaque vin créé déclenche une fonction serveur (indexation de recherche) : l'écriture
  // en file étale la charge.
  Future<void> createMany(List<Map<String, dynamic>> fieldsList,
      {required String establishmentId, void Function(int done)? onProgress, Duration commitTimeout = kWineImportCommitTimeout}) async {
    if (fieldsList.isEmpty) return;
    var done = 0;
    try {
      final last = await _col(establishmentId).orderBy('rank', descending: true).limit(1).get();
      final first = last.docs.isEmpty ? 0 : ((last.docs.first.data()['rank'] as num?)?.toInt() ?? 0) + 1;
      for (final fields in fieldsList) {
        _assertWritable(fields);
        final batch = _db.batch();
        _stageCreate(batch, fields, establishmentId, first + done, null);
        try {
          await batch.commit().timeout(commitTimeout);
        } on TimeoutException catch (e) {
          // Hors ligne, le commit n'aboutit pas : l'écriture est en file locale et partira au retour du réseau. On la
          // compte comme faite (`done + 1`) pour que la reprise ne l'écrive pas une seconde fois. Limite : si le
          // serveur refuse plus tard cette écriture en file, ce vin manquera.
          throw WineImportInterrupted(done + 1, e);
        }
        done++;
        onProgress?.call(done);
      }
    } on WineImportInterrupted {
      rethrow;
    } catch (e) {
      throw WineImportInterrupted(done, e);
    }
  }

  /// Les deux écritures d'une création (vin du catalogue + entrée de carte), sans commit.
  DocumentReference<Map<String, dynamic>> _stageCreate(
      WriteBatch batch, Map<String, dynamic> fields, String establishmentId, int rank, String? wineId) {
    final wine = wineId == null ? _wines.doc() : _wines.doc(wineId);
    if (wineId == null) {
      batch.set(wine, {
        for (final k in const ['name', 'region', 'appellation', 'country', 'image'])
          if (fields[k] != null) k: fields[k],
        'establishmentIds': [establishmentId],
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.update(wine, {'establishmentIds': FieldValue.arrayUnion([establishmentId])});
    }
    final entry = _col(establishmentId).doc();
    batch.set(entry, {
      ...fields,
      'wineId': wine.id,
      'rank': rank,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return entry;
  }

  /// Modification par champs explicites. Un prix à `null` l'efface.
  Future<void> updateFields(String estId, String entryId, Map<String, dynamic> fields) async {
    _assertWritable(fields);
    await _col(estId).doc(entryId).update({...fields, 'updatedAt': FieldValue.serverTimestamp()});
  }

  /// Retire l'entrée ; l'établissement quitte le `establishmentIds` du vin du catalogue, sauf si une autre
  /// entrée de la même carte pointe encore sur ce vin.
  Future<void> delete(String estId, WineEntry entry) async {
    final batch = _db.batch()..delete(_col(estId).doc(entry.id));
    if (entry.wineId.isNotEmpty) {
      final siblings = await _col(estId).where('wineId', isEqualTo: entry.wineId).limit(2).get();
      final stillUsed = siblings.docs.any((d) => d.id != entry.id);
      final wine = await _wines.doc(entry.wineId).get();
      if (!stillUsed && wine.exists) {
        batch.update(_wines.doc(entry.wineId), {'establishmentIds': FieldValue.arrayRemove([estId])});
      }
    }
    await batch.commit();
  }

  /// Nouvel ordre complet de la carte, en un seul batch (rank = position).
  Future<void> reorder(String estId, List<String> orderedIds) async {
    final batch = _db.batch();
    for (var i = 0; i < orderedIds.length; i++) {
      batch.update(_col(estId).doc(orderedIds[i]), {'rank': i, 'updatedAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
  }

  void _assertWritable(Map<String, dynamic> fields) {
    assert(fields.keys.every(_kWritableFields.contains),
        'champ non inscriptible: ${fields.keys.where((k) => !_kWritableFields.contains(k))}');
  }
}
