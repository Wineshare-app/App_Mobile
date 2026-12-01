import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../consts/firestore_collections.dart';
import '../models/wine_model.dart';
import '../utils/geo.dart';

class WineRepository {
  final FirebaseFirestore _db;
  WineRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  Future<List<WineModel>> fetchAll() async {
    final snap = await _db.collection(FsCollections.wines).get();
    return snap.docs.map((d) {
      try {
        return WineModel.fromDoc(d);
      } catch (e) {
        debugPrint('wine ${d.id} ignoré: $e');
        return null;
      }
    }).whereType<WineModel>().toList();
  }

  /// Carte des vins d'un établissement (U4.5). La collection est petite : une seule requête,
  /// l'appelant tronque pour l'aperçu et utilise `length` comme total (« 3 / 27 »).
  Future<List<WineModel>> forEstablishment(String establishmentId) async {
    final snap = await _db.collection(FsCollections.wines).where('establishmentIds', arrayContains: establishmentId).get();
    return snap.docs.map((d) {
      try {
        return WineModel.fromDoc(d);
      } catch (e) {
        debugPrint('wine ${d.id} ignoré: $e');
        return null;
      }
    }).whereType<WineModel>().toList();
  }

  /// Début d'un mot du nom (insensible casse/accents) ; les vins de [establishmentId] d'abord, puis les débuts de nom, sinon ordre d'entrée.
  List<WineModel> suggest(List<WineModel> all, String prefix, {String? establishmentId, int max = 5}) {
    final p = normalize(prefix.trim());
    if (p.isEmpty) return const [];
    final word = RegExp('(^|[\\s\\-\'’])${RegExp.escape(p)}');
    final ranked = <(int, WineModel)>[];
    for (final w in all) {
      final n = normalize(w.name);
      final starts = n.startsWith(p);
      if (!starts && !word.hasMatch(n)) continue;
      ranked.add(((establishmentId != null && w.establishmentIds.contains(establishmentId) ? 0 : 2) + (starts ? 0 : 1), w));
    }
    // Tri stable : à rang égal, l'ordre d'entrée est conservé.
    return [for (final r in [0, 1, 2, 3]) ...ranked.where((e) => e.$1 == r).map((e) => e.$2)].take(max).toList();
  }
}
