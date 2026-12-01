import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';

/// Dossier KYB du pro (`kyb/{uid}`) et ses pièces (Storage). Les règles n'autorisent le pro à écrire que les
/// champs ci-dessous : `rejectionReason`, `reviewedAt`, `reviewedBy` et `migrated` appartiennent à l'administration.
///
/// Aucun journal ici : noms, raison sociale, chemins et erreurs sont des données personnelles (Crashlytics est
/// actif en release).
class KybRepository {
  final FirebaseFirestore _db;
  final MediaStorage _storage;
  KybRepository(this._db, this._storage);

  DocumentReference<Map<String, dynamic>> _doc(String uid) => _db.collection(kKybCollection).doc(uid);

  /// `null` tant que le pro n'a rien soumis.
  Stream<KybDossier?> watch(String uid) => _doc(uid).snapshots().map(_read);

  Future<KybDossier?> fetch(String uid) async => _read(await _doc(uid).get());

  static KybDossier? _read(DocumentSnapshot<Map<String, dynamic>> s) => s.exists ? KybDossier.fromMap(s.data() ?? const {}) : null;

  /// Envoie les pièces de [newFiles] (par `put` : sans URL de téléchargement, que les règles refusent au pro), puis
  /// écrit le dossier en `PENDING`. [resubmission] (dossier refusé) = `update`, qui laisse motif et revue intacts ;
  /// sinon `set`. [keepLicense4] : la licence IV déjà envoyée est conservée. Pièce d'identité et KBIS absents de
  /// [newFiles] à la nouvelle soumission = pièces déjà envoyées, conservées.
  Future<void> submit({
    required String uid,
    required String lastName,
    required String firstName,
    required String companyName,
    required Map<KybDoc, File> newFiles,
    bool keepLicense4 = false,
    bool resubmission = false,
  }) async {
    // Tout est contrôlé avant le premier envoi : jamais de pièce envoyée pour un dossier qui ne sera pas écrit.
    final types = {for (final e in newFiles.entries) e.key: kybContentType(e.value.path)};
    if (types.values.any((t) => t == null)) throw ArgumentError('type de fichier non accepté');
    if (!resubmission && !(newFiles.containsKey(KybDoc.identity) && newFiles.containsKey(KybDoc.kbis))) {
      throw ArgumentError('pièces requises manquantes');
    }
    for (final e in newFiles.entries) {
      await _storage.put(path: kybDocPath(uid, e.key), file: e.value, contentType: types[e.key]!);
    }
    final fields = <String, dynamic>{
      'lastName': lastName.trim(),
      'firstName': firstName.trim(),
      'companyName': companyName.trim(),
      'identityDocPath': kybDocPath(uid, KybDoc.identity),
      'kbisDocPath': kybDocPath(uid, KybDoc.kbis),
      'license4DocPath': newFiles.containsKey(KybDoc.license4) || keepLicense4 ? kybDocPath(uid, KybDoc.license4) : null,
      'kybStatus': KybStatus.pending.wire,
      'submittedAt': FieldValue.serverTimestamp(),
    };
    await (resubmission ? _doc(uid).update(fields) : _doc(uid).set(fields));
  }
}
