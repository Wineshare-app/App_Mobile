import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/util/explore_search.dart';
import 'package:wineshare/util/opening_hours.dart';
import 'package:wineshare/util/wine_price.dart';

/// Libellés traduits d'Explorer et des Promotions (même convention que `EventLabels`).
abstract class ExploreLabels {
  /// Clés `zero` / `one` / `other` choisies ici (même rendu que `.plural()` en français, 0 au
  /// singulier) : le choix est explicite et ne dépend pas des règles de pluriel d'intl. Toutes prennent `{n}`.
  static String _count(String key, int n, [Map<String, String> args = const {}]) =>
      '$key.${n == 0 ? 'zero' : n == 1 ? 'one' : 'other'}'.tr(namedArgs: {'n': '$n', ...args});

  /// « Bar à vin », « Caviste » ; vide pour un type inconnu.
  static String type(String t) => switch (t) {
        'bar' => 'app.explore.type.bar'.tr(),
        'caviste' => 'app.explore.type.caviste'.tr(),
        _ => '',
      };

  /// « 0 résultat », « 1 résultat », « 3 résultats ».
  static String results(int n) => _count('app.explore.results', n);

  /// « Disponible chez Le Barav & 2 autres établissements ».
  static String availableAt(WineOffer o) {
    final place = o.shown.place.e.name;
    final others = o.places.length - 1;
    return others == 0
        ? 'app.explore.available-at'.tr(namedArgs: {'place': place})
        : _count('app.explore.available-at-others', others, {'place': place});
  }

  /// Montant et unité du prix d'un lieu (« 12 € » + « / bouteille ») ; `null` si aucun prix.
  static ({String amount, String unit})? price(WinePlace p) {
    final d = displayPrice(glass: p.glassPrice, bottle: p.bottlePrice);
    if (d == null) return null;
    return (amount: formatEuros(d.amount), unit: (d.glass ? 'app.explore.price-glass' : 'app.explore.price-bottle').tr());
  }

  /// « 1,2 km · Paris 3e » (carte de la liste).
  static String distanceCity(PlaceHit p) => [
        if (p.distanceMeters != null) formatDistance(p.distanceMeters!),
        if (p.e.city.isNotEmpty) p.e.city,
      ].join(' · ');

  /// « 1,2 km · Ouvert jusqu'à 23h » (carte du bas de la carte géographique).
  static String distanceOpenUntil(PlaceHit p, DateTime now) {
    final until = OpeningHours.openUntilLabel(p.e.openingHours, now: now);
    return [
      if (p.distanceMeters != null) formatDistance(p.distanceMeters!),
      if (until != null) 'app.explore.open-until'.tr(namedArgs: {'time': until}),
    ].join(' · ');
  }

  /// « 4 évènements • 8 promos ce week-end ».
  static String bannerSubtitle(int events, int promos) => 'app.explore.banner.weekend'.tr(namedArgs: {
        'events': _count('app.explore.banner.events', events),
        'promos': _count('app.explore.banner.promos', promos),
      });

  /// « Valable jusqu'au 1er juillet » (liste) ou « … 30 juin 2026 » (fiche), calculé depuis
  /// `validUntil` ; sans date, le libellé stocké par le pro.
  static String validity(ExplorePromotion p, {required bool withYear}) {
    final d = p.validUntil;
    if (d == null) return p.promo.validityLabel;
    final day = d.day == 1 ? 'app.promotions.first-day'.tr() : '${d.day}';
    final date = [day, 'date.month-index.${d.month}'.tr(), if (withYear) '${d.year}'].join(' ');
    return 'app.promotions.valid-until'.tr(namedArgs: {'date': date});
  }

  /// « À partir de 50 € d'achat » (réduction en montant) ; vide sans seuil. Écrit par l'app pro (`minPurchase`).
  static String minPurchase(double amount) =>
      amount > 0 ? 'app.promotions.min-purchase'.tr(namedArgs: {'amount': formatEuros(amount)}) : '';

  /// « Le Barav, Paris 3e » ; le nom seul sans ville.
  static String place(EstablishmentModel e) =>
      e.city.isEmpty ? e.name : 'app.promotions.place'.tr(namedArgs: {'name': e.name, 'city': e.city});
}
