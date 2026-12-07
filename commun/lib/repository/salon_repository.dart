import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/salon_model.dart';

class SalonRepository {
  final FirebaseFirestore _db;
  SalonRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// Les salons publiés, en temps réel. Le filtre `visible` est exigé par les règles.
  Stream<List<SalonModel>> watchVisible() => _db.collection('salons').where('visible', isEqualTo: true).snapshots().map((s) => s.docs
      .map((d) {
        try {
          return SalonModel.fromJson(d.id, d.data());
        } catch (e) {
          debugPrint('salon ${d.id} ignoré: $e');
          return null;
        }
      })
      .whereType<SalonModel>()
      .toList());
}
