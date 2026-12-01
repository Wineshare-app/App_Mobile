import 'package:cloud_firestore/cloud_firestore.dart';

/// `users/{uid}/notifications/{id}`, écrit par le serveur seul (spec notifications internes, contrat de données).
/// Lecture tolérante : un document au format du skeleton (`sender`, `metadata`) ou un champ mal typé donne des
/// valeurs vides, jamais une exception qui ferait planter toute la liste.
class AppNotification {
  final String id;

  /// `like`, `comment`, `reply`, `post`, `share`, `new_post`, `friend_request`, `friend_accepted`, `friend_declined`,
  /// `event_updated`, `event_cancelled`, `event_reminder`.
  final String type;
  final String title;
  final String body;
  final String? avatarUrl;

  /// Extrait du commentaire, `comment` et `reply` seulement.
  final String? excerpt;

  /// Chemin de destination, à valider par une liste blanche (propre à chaque app) avant tout usage.
  final String? route;

  /// Auteur : sert aux boutons Accepter / Refuser d'une demande d'ami.
  final String? actorId;

  /// `null` tant que l'horodatage serveur n'est pas revenu.
  final DateTime? sendAt;
  final bool isRead;

  const AppNotification({
    required this.id,
    this.type = '',
    this.title = '',
    this.body = '',
    this.avatarUrl,
    this.excerpt,
    this.route,
    this.actorId,
    this.sendAt,
    this.isRead = false,
  });

  /// Champ absent ou mal typé = lu : seul le serveur écrit `isRead: false`, et un document sans ce champ ne
  /// doit pas gonfler la pastille sans pouvoir être marqué lu.
  factory AppNotification.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data() ?? const <String, dynamic>{};
    String? text(String key) => data[key] is String ? data[key] as String : null;
    final sendAt = data['sendAt'];
    return AppNotification(
      id: d.id,
      type: text('type') ?? '',
      title: text('title') ?? '',
      body: text('body') ?? '',
      avatarUrl: text('avatarUrl'),
      excerpt: text('excerpt'),
      route: text('route'),
      actorId: text('actorId'),
      sendAt: sendAt is Timestamp ? sendAt.toDate() : null,
      isRead: data['isRead'] != false,
    );
  }

  bool get isFriendRequest => type == 'friend_request';
}
