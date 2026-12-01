import 'package:flutter/foundation.dart';

/// Données du correspondant pour l'en-tête d'un chat (kosmos_chat affiche le pseudo, puis le prénom, sinon « utilisateur
/// supprimé »). Le pseudo est masqué au profit du nom : prénom, sinon nom, sinon pseudo, sinon [memberLabel]. Une map vide
/// (document absent) est rendue telle quelle : seul ce cas montre « utilisateur supprimé ».
///
/// kosmos_chat passe ces données à `SocialUser.fromJson` sans garde : un champ du document `users` mal typé y lèverait et
/// laisserait le correspondant absent (vocal reçu en erreur). Les champs lus par fromJson sont donc remis au bon type.
Map<String, dynamic> chatUserData(Map<String, dynamic> user, {required String memberLabel}) {
  if (user.isEmpty) return user;
  String clean(Object? v) => v is String ? v.trim() : '';
  final name = [user['firstname'], user['lastname'], user['pseudo']].map(clean).firstWhere((s) => s.isNotEmpty, orElse: () => memberLabel);
  final out = {...user, 'firstname': name, 'pseudo': null};
  for (final k in const ['lastname', 'phone', 'email', 'profileImage']) {
    if (out[k] != null && out[k] is! String) out[k] = null;
  }
  if (out['rating'] != null && out['rating'] is! num) out['rating'] = null;
  final image = out['userProfileImage'];
  if (image is Map) {
    final url = image['url'], compressed = image['compressedUrl'];
    out['userProfileImage'] = {if (url is String) 'url': url, if (compressed is String) 'compressedUrl': compressed};
  } else if (image != null) {
    out['userProfileImage'] = null;
  }
  return out;
}

/// [chatUserData] autour de la lecture des données : une lecture en échec (réseau, droits) donne un correspondant présent
/// mais dégradé (« Membre WineShare »), jamais une exception qui le laisserait absent de la liste du chat.
Future<Map<String, dynamic>> chatUserDataSafe(Future<Map<String, dynamic>> Function() read, {required String memberLabel}) async {
  try {
    return chatUserData(await read(), memberLabel: memberLabel);
  } catch (e) {
    debugPrint('données du correspondant illisibles: $e');
    return chatUserData({'firstname': ''}, memberLabel: memberLabel);
  }
}
