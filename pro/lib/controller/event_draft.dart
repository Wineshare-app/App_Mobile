import 'dart:io';

import 'package:commun/commun.dart';

/// Champs du formulaire évènement (p-086 / p-087) qui peuvent porter une erreur affichée.
enum EventField { startAt, endAt, capacity, onSitePrice, registrationUrl }

/// Brouillon du formulaire évènement, immuable : la page en tient un et le remplace à chaque saisie.
///
/// Deux niveaux de contrôle. [isComplete] : tous les champs obligatoires sont remplis ; il ne produit
/// AUCUN message, le bouton reste simplement inactif (un formulaire vierge couvert d'erreurs serait
/// agressif). [errors] : une valeur saisie est incohérente ; le message s'affiche sous le champ.
class EventDraft {
  final String title, description, capacity;
  final EventCategory? category;

  /// Payant sur place (R08) ; null = pas encore répondu. [onSitePrice] : texte saisi.
  final bool? paidOnSite;
  final String onSitePrice;
  final DateTime? startAt, endAt;

  /// Lien de réservation externe, facultatif : texte saisi. [hadRegistrationUrl] : l'évènement en avait un en base,
  /// donc le vider doit l'effacer (null) ; sans lien d'origine la clé n'est jamais envoyée.
  final String registrationUrl;
  final bool hadRegistrationUrl;

  /// Nouvelle couverture choisie, envoyée au Storage seulement à la soumission.
  final File? newImage;

  /// Couverture déjà en ligne (modification).
  final String? imageUrl;

  /// Inscrits existants : 0 à la création, plancher du nombre de places en modification — sinon
  /// « 30 / 12 inscrits » et `isFull` à tort.
  final int registeredCount;
  final bool isEdit;

  const EventDraft({
    this.title = '',
    this.description = '',
    this.capacity = '',
    this.category,
    this.paidOnSite,
    this.onSitePrice = '',
    this.startAt,
    this.endAt,
    this.registrationUrl = '',
    this.hadRegistrationUrl = false,
    this.newImage,
    this.imageUrl,
    this.registeredCount = 0,
    this.isEdit = false,
  });

  factory EventDraft.fromEvent(EventModel? e) => e == null
      ? const EventDraft()
      : EventDraft(
          title: e.title,
          description: e.description,
          capacity: e.capacity > 0 ? '${e.capacity}' : '',
          // Un document sans catégorie (seed ancien) s'ouvre sans chip choisie : le pro doit en choisir une,
          // sinon l'évènement reste invisible dans le filtre client p-041.
          category: e.category == EventCategory.unknown ? null : e.category,
          // null pour un ancien évènement : le pro doit choisir.
          paidOnSite: e.paidOnSite,
          onSitePrice: e.onSitePrice == null ? '' : _fmt(e.onSitePrice!),
          startAt: e.startAt,
          endAt: e.endAt,
          registrationUrl: e.registrationUrl ?? '',
          hadRegistrationUrl: e.registrationUrl != null,
          imageUrl: e.image,
          registeredCount: e.registeredCount,
          isEdit: true,
        );

  EventDraft copyWith({String? title, String? description, String? capacity, EventCategory? category, bool? paidOnSite, String? onSitePrice, DateTime? startAt, DateTime? endAt, String? registrationUrl, File? newImage}) =>
      EventDraft(
        title: title ?? this.title,
        description: description ?? this.description,
        capacity: capacity ?? this.capacity,
        category: category ?? this.category,
        paidOnSite: paidOnSite ?? this.paidOnSite,
        onSitePrice: onSitePrice ?? this.onSitePrice,
        startAt: startAt ?? this.startAt,
        endAt: endAt ?? this.endAt,
        registrationUrl: registrationUrl ?? this.registrationUrl,
        hadRegistrationUrl: hadRegistrationUrl,
        newImage: newImage ?? this.newImage,
        imageUrl: imageUrl,
        registeredCount: registeredCount,
        isEdit: isEdit,
      );

  int? get capacityValue => int.tryParse(capacity.trim());

  /// Même lecture que `_num` de promo_draft.
  double? get onSitePriceValue => double.tryParse(onSitePrice.trim().replaceAll(',', '.'));

  bool get isComplete =>
      title.trim().isNotEmpty &&
      category != null &&
      startAt != null &&
      endAt != null &&
      capacityValue != null &&
      paidOnSite != null &&
      (paidOnSite == false || onSitePriceValue != null);

  /// Clés de traduction des erreurs, par champ. Seulement les valeurs saisies et incohérentes.
  Map<EventField, String> errors(DateTime now) {
    final out = <EventField, String>{};
    final start = startAt, end = endAt;
    if (!isEdit && start != null && !start.isAfter(now)) out[EventField.startAt] = 'app.events.form.errors.start-past';
    if (start != null && end != null && !end.isAfter(start)) out[EventField.endAt] = 'app.events.form.errors.end-before';
    final places = capacityValue;
    if (places != null && places < 1) {
      out[EventField.capacity] = 'app.events.form.errors.capacity';
    } else if (places != null && places < registeredCount) {
      out[EventField.capacity] = 'app.events.form.errors.capacity-below';
    }
    final price = onSitePriceValue;
    if (paidOnSite == true && onSitePrice.trim().isNotEmpty && (price == null || price <= 0)) {
      out[EventField.onSitePrice] = 'app.events.form.errors.on-site-price';
    }
    final link = registrationUrl.trim();
    if (link.isNotEmpty && parseRegistrationUri(link) == null) out[EventField.registrationUrl] = 'app.events.form.errors.registration-url';
    return out;
  }

  bool canSubmit(DateTime now) => isComplete && errors(now).isEmpty;

  /// Clés de la liste blanche d'`EventProRepository` seulement. `image` n'est émise que si elle est connue :
  /// un `update` avec `image: null` l'effacerait en base.
  Map<String, dynamic> toFields({String? imageUrl}) {
    final image = imageUrl ?? this.imageUrl;
    return {
      'title': title.trim(),
      'description': description.trim(),
      'category': category!.name,
      'startAt': startAt,
      'endAt': endAt,
      'capacity': capacityValue,
      'paidOnSite': paidOnSite,
      'onSitePrice': paidOnSite == true ? onSitePriceValue : null,
      if (image != null) 'image': image,
      // Sans lien, la clé n'est envoyée que pour effacer un lien existant : les règles Firestore refusent une clé inconnue tant qu'elles ne sont pas déployées.
      if (registrationUrl.trim().isNotEmpty) 'registrationUrl': registrationUrl.trim() else if (hadRegistrationUrl) 'registrationUrl': null,
    };
  }

  /// Même contenu (pour la modale p-095 : quitter un formulaire modifié).
  bool sameAs(EventDraft o) =>
      title == o.title &&
      description == o.description &&
      capacity == o.capacity &&
      category == o.category &&
      paidOnSite == o.paidOnSite &&
      onSitePrice == o.onSitePrice &&
      startAt == o.startAt &&
      endAt == o.endAt &&
      registrationUrl == o.registrationUrl &&
      newImage?.path == o.newImage?.path;
}

/// « 15 », « 12,5 » : même règle que promo_draft.
String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toString().replaceAll('.', ',');
