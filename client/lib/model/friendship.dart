import 'package:cloud_firestore/cloud_firestore.dart';

/// `friendships/{uidA_uidB}` (spec réseau §2.1). Hors de `FsCollections` : commun est figé.
const String kFriendships = 'friendships';

enum FriendStatus { none, sent, received, friends }

/// Relation entre deux particuliers : invitation en attente ou amitié acceptée. Refus, annulation,
/// retrait et blocage suppriment le document (pas d'état « refusé »).
class Friendship {
  final String id;
  final String from;
  final String to;
  final bool accepted;

  /// Envoi ou dernier renvoi ; `null` tant que l'horodatage serveur n'est pas revenu.
  final DateTime? sentAt;
  final DateTime? acceptedAt;

  const Friendship({required this.id, required this.from, required this.to, this.accepted = false, this.sentAt, this.acceptedAt});

  factory Friendship.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final data = d.data() ?? const {};
    return Friendship(
      id: d.id,
      from: data['from'] as String? ?? '',
      to: data['to'] as String? ?? '',
      accepted: data['status'] == 'accepted',
      sentAt: (data['sentAt'] as Timestamp?)?.toDate(),
      acceptedAt: (data['acceptedAt'] as Timestamp?)?.toDate(),
    );
  }

  String other(String me) => from == me ? to : from;

  FriendStatus statusFor(String me) => accepted ? FriendStatus.friends : (from == me ? FriendStatus.sent : FriendStatus.received);
}

/// Id de la paire : les deux uids triés, joints par `_` (même règle que `tchat`).
String friendshipId(String a, String b) => a.compareTo(b) < 0 ? '${a}_$b' : '${b}_$a';

/// « Renvoyer » à partir de 24 h, ✕ avant.
bool canResend(DateTime? sentAt, {DateTime? now}) => sentAt != null && (now ?? DateTime.now()).difference(sentAt) >= const Duration(hours: 24);
