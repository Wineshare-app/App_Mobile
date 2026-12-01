abstract class FsCollections {
  static const String users = "users";
  static const String metadata = "metadata"; // sous-collection users/{uid}/metadata
  static const String referralCodes = "referral_codes";
  /// pseudos/{pseudoEnMinuscules} = { uid } — réservation d'un pseudo unique, écrite avec users/{uid}.pseudo.
  static const String pseudos = "pseudos";
  static const String establishments = "establishments";
  static const String wines = "wines";
  static const String events = "events";
  /// users/{uid}/reservations/{eventId} — participation à un événement (brique Événements).
  static const String reservations = "reservations";
  static const String promotions = "promotions";
  static const String articles = "articles";
  static const String posts = "posts";
  static const String likes = "likes"; // sous-collection users/{uid}/likes/{postId}
  static const String commentary = "commentary"; // sous-collection posts/{id}/commentary (layout kosmos_commentary)
  /// users/{uid}/following/{otherUid} — abonnements (brique 3).
  static const String following = 'following';
  /// users/{uid}/followers/{otherUid} — miroir des abonnements.
  static const String followers = 'followers';
  /// users/{uid}/tastedWines/{wineId} — vins distincts dégustés (compteur « Vins »).
  static const String tastedWines = 'tastedWines';
  /// users/{uid}/notifications/{id} — fil de notifications internes, écrit par le serveur seul.
  static const String notifications = 'notifications';
}
