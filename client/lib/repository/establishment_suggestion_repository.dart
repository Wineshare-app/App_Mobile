import 'package:cloud_firestore/cloud_firestore.dart';

/// Suggestions d'établissement à référencer : `establishmentSuggestions/{id}`, création seule par l'utilisateur connecté (règles), traitée
/// ensuite dans le back-office.
class EstablishmentSuggestionRepository {
  final FirebaseFirestore _db;
  EstablishmentSuggestionRepository([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  /// [name] obligatoire (2 à 200 caractères) ; les autres champs, vides, sont écrits à null. [type] : « bar à vin », « caviste » ou null.
  Future<void> suggest({required String uid, required String name, String city = '', String address = '', String? type, String note = ''}) {
    String? opt(String v, int max) {
      final t = v.trim();
      return t.isEmpty ? null : (t.length > max ? t.substring(0, max) : t);
    }

    final n = name.trim();
    if (n.length < 2) throw ArgumentError('nom trop court');
    return _db.collection('establishmentSuggestions').add({
      'name': n.length > 200 ? n.substring(0, 200) : n,
      'city': opt(city, 100),
      'address': opt(address, 300),
      'type': type, // 'bar à vin', 'caviste' ou null
      'note': opt(note, 1000),
      'userId': uid,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
