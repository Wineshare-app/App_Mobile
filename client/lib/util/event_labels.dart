import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:wineshare/util/event_dates.dart';
import 'package:wineshare/util/wine_price.dart';

/// Libellés de la section Événements : les widgets partagés ne connaissent ni les traductions
/// ni le format des dates, l'app les leur passe (même convention que WsEstablishmentCardLabels).
abstract class EventLabels {
  /// Catégories proposées par la rangée de chips et la feuille de filtres, dans l'ordre de la maquette.
  static const List<EventCategory> filterCategories = [
    EventCategory.degustation,
    EventCategory.atelier,
    EventCategory.soiree,
    EventCategory.salon,
  ];

  static String category(EventCategory c) => 'app.events.category.${c.name}'.tr();

  /// « 8 places restantes » / « 1 place restante » / « Complet ».
  static String seats(EventModel e) {
    if (e.isFull) return 'app.events.seats-full'.tr();
    if (e.seatsLeft == 1) return 'app.events.seats-one'.tr();
    return 'app.events.seats'.tr(namedArgs: {'n': '${e.seatsLeft}'});
  }

  /// « 8/30 places restantes » — fiche.
  static String seatsDetail(EventModel e) => e.isFull
      ? 'app.events.seats-full'.tr()
      : 'app.events.seats-detail'.tr(namedArgs: {'left': '${e.seatsLeft}', 'total': '${e.capacity}'});

  /// « 50 pts VIP » ; vide si l'événement ne coûte rien.
  static String points(EventModel e) => e.costsPoints ? 'app.events.points'.tr(namedArgs: {'n': '${e.vipCost}'}) : '';

  /// « Payant sur place : 12,50 € » / « Gratuit sur place » ; null si non renseigné (R08).
  static String? onSite(EventModel e) {
    if (e.paidOnSite == true && e.onSitePrice != null) {
      return 'app.events.on-site-paid'.tr(namedArgs: {'price': formatEuros(e.onSitePrice!)});
    }
    return e.paidOnSite == false ? 'app.events.on-site-free'.tr() : null;
  }

  static WsEventCardLabels card(EventModel e) {
    final (day, month) = e.startAt == null ? ('', '') : EventDates.badge(e.startAt!);
    final when = e.startAt == null ? '' : EventDates.time(e.startAt!);
    return WsEventCardLabels(
      day: day,
      month: month,
      category: category(e.category),
      whereAndWhen: [e.venueShort, when].where((s) => s.isNotEmpty).join(' · '),
      seats: seats(e),
      partner: 'app.events.partner'.tr(),
      points: points(e),
    );
  }
}
