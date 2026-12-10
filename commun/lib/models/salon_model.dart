import 'package:cloud_firestore/cloud_firestore.dart';
import 'post_model.dart';

/// Où en est un salon à un instant donné (tag affiché par l'app).
enum SalonStatus { upcoming, ongoing, past }

/// salons/{id}, écrit par le back-office seul.
class SalonModel {
  final String id, name, description, address, city, hours;
  final String? image, ticketUrl;
  final double? lat, lng;

  /// Prix d'entrée en euros ; 0 = gratuit, null = non renseigné.
  final double? price;
  final List<String> exhibitors;
  final DateTime startAt, endAt;

  const SalonModel({
    required this.id,
    required this.name,
    required this.startAt,
    required this.endAt,
    this.description = '',
    this.address = '',
    this.city = '',
    this.hours = '',
    this.image,
    this.ticketUrl,
    this.lat,
    this.lng,
    this.price,
    this.exhibitors = const [],
  });

  /// Lève si le nom ou les dates manquent : le dépôt ignore alors la fiche.
  factory SalonModel.fromJson(String id, Map<String, dynamic> json) {
    final location = json['location'] as Map?;
    return SalonModel(
      id: id,
      name: json['name'] as String,
      startAt: (json['startAt'] as Timestamp).toDate(),
      endAt: (json['endAt'] as Timestamp).toDate(),
      description: json['description'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      hours: json['hours'] as String? ?? '',
      image: json['image'] as String?,
      ticketUrl: json['ticketUrl'] as String?,
      lat: (location?['lat'] as num?)?.toDouble(),
      lng: (location?['lng'] as num?)?.toDouble(),
      price: (json['price'] as num?)?.toDouble(),
      exhibitors: [...(json['exhibitors'] as List? ?? const []).whereType<String>()],
    );
  }

  SalonStatus status(DateTime now) => now.isBefore(startAt) ? SalonStatus.upcoming : (now.isAfter(endAt) ? SalonStatus.past : SalonStatus.ongoing);

  /// Fenêtre pendant laquelle on peut encore publier « au salon » une fois qu'il est terminé (on poste souvent le lendemain).
  static const Duration tagGrace = Duration(days: 3);

  /// Un salon se tague quand on y est : en cours, ou terminé depuis moins de [tagGrace]. Jamais avant son début (« prochainement »).
  bool canBeTagged(DateTime now) => !now.isBefore(startAt) && !now.isAfter(endAt.add(tagGrace));

  /// Instantané porté par une publication qui identifie ce salon, à la place d'un établissement.
  PostEstablishment toPostSnapshot() => PostEstablishment(id: id, name: name, city: city, lat: lat, lng: lng);
}

/// En cours d'abord, puis à venir (le plus proche d'abord), puis terminés (le plus récent d'abord).
List<SalonModel> sortSalons(Iterable<SalonModel> salons, DateTime now) => salons.toList()
  ..sort((a, b) {
    final sa = a.status(now), sb = b.status(now);
    int rank(SalonStatus s) => const [SalonStatus.ongoing, SalonStatus.upcoming, SalonStatus.past].indexOf(s);
    if (sa != sb) return rank(sa) - rank(sb);
    return sa == SalonStatus.past ? b.endAt.compareTo(a.endAt) : a.startAt.compareTo(b.startAt);
  });
