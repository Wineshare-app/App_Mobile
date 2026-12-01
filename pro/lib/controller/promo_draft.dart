import 'dart:io';

import '../model/pro_promotion.dart';

/// Champs du formulaire promotion (p-089 / p-090 / p-108) qui peuvent porter une erreur affichée.
enum PromoField { value, minPurchase, validUntil }

/// Brouillon du formulaire promotion, immuable. Mêmes niveaux que `EventDraft` : [isComplete] sans
/// message (le bouton reste inactif), [errors] pour les valeurs saisies et incohérentes.
class PromoDraft {
  /// [value] et [minPurchase] restent en texte, tels que saisis : changer de type les conserve, ils
  /// réapparaissent si l'on revient au type.
  final String title, description, value, minPurchase;
  final PromoDiscountType type;

  /// Jours civils, tenus à 0 h dans le brouillon ([fromPromotion], [copyWith]) : la fin relue à 23:59:59
  /// puis rechoisie au sélecteur ne doit pas marquer le formulaire modifié. [toPromotion] écrit le début
  /// à 0 h et la fin à 23:59:59 (une promo « jusqu'au 30/06 » vaut toute la journée du 30).
  final DateTime? startAt, validUntil;

  /// Nouvelle couverture choisie, envoyée au Storage seulement à la soumission.
  final File? newImage;

  /// Couverture déjà en ligne (modification).
  final String? imageUrl;
  final bool isEdit;

  const PromoDraft({
    this.title = '',
    this.description = '',
    this.value = '',
    this.minPurchase = '',
    this.type = PromoDiscountType.percent,
    this.startAt,
    this.validUntil,
    this.newImage,
    this.imageUrl,
    this.isEdit = false,
  });

  factory PromoDraft.fromPromotion(ProPromotion? p, {required DateTime today}) {
    if (p == null) return PromoDraft(startAt: DateTime(today.year, today.month, today.day));
    // Documents du seed : pas de `discountType`. On repart d'un pourcentage vide plutôt que d'inventer
    // une valeur à partir du badge stocké.
    final known = p.discountType != PromoDiscountType.unknown;
    return PromoDraft(
      title: p.title,
      description: p.description,
      type: known ? p.discountType : PromoDiscountType.percent,
      value: known && p.discountType != PromoDiscountType.twoPlusOne ? _fmt(p.discountValue) : '',
      minPurchase: p.minPurchase > 0 ? _fmt(p.minPurchase) : '',
      startAt: _day(p.startAt),
      validUntil: _day(p.validUntil),
      imageUrl: p.image,
      isEdit: true,
    );
  }

  PromoDraft copyWith({
    String? title,
    String? description,
    String? value,
    String? minPurchase,
    PromoDiscountType? type,
    DateTime? startAt,
    DateTime? validUntil,
    File? newImage,
  }) =>
      PromoDraft(
        title: title ?? this.title,
        description: description ?? this.description,
        value: value ?? this.value,
        minPurchase: minPurchase ?? this.minPurchase,
        type: type ?? this.type,
        startAt: _day(startAt ?? this.startAt),
        validUntil: _day(validUntil ?? this.validUntil),
        newImage: newImage ?? this.newImage,
        imageUrl: imageUrl,
        isEdit: isEdit,
      );

  /// « 2 + 1 offert » n'a pas de valeur ; seul le montant fixe a un seuil d'achat.
  bool get hasValue => type != PromoDiscountType.twoPlusOne;
  bool get hasMinPurchase => type == PromoDiscountType.amount;

  double? get valueNumber => _num(value);

  /// Vide = pas de seuil (0) ; illisible = `null`.
  double? get minPurchaseNumber => minPurchase.trim().isEmpty ? 0 : _num(minPurchase);

  bool get isComplete =>
      title.trim().isNotEmpty && startAt != null && validUntil != null && (!hasValue || valueNumber != null);

  /// Clés de traduction des erreurs, par champ. Seulement les valeurs saisies et incohérentes ; une saisie
  /// illisible (« 1,2,3 », « , », que le filtre du clavier laisse passer) a son message.
  Map<PromoField, String> errors(DateTime now) {
    final out = <PromoField, String>{};
    final v = valueNumber;
    if (hasValue && v == null && value.trim().isNotEmpty) {
      out[PromoField.value] = _kNumberError;
    } else if (hasValue && v != null && v <= 0) {
      out[PromoField.value] = 'app.events.promo-form.errors.value';
    } else if (type == PromoDiscountType.percent && v != null && v > 100) {
      out[PromoField.value] = 'app.events.promo-form.errors.percent';
    }
    final min = minPurchaseNumber;
    if (hasMinPurchase && min == null) {
      out[PromoField.minPurchase] = _kNumberError;
    } else if (hasMinPurchase && min! < 0) {
      out[PromoField.minPurchase] = 'app.events.promo-form.errors.min-purchase';
    }
    final start = startAt, end = validUntil;
    if (start != null && end != null && _endOfDay(end).isBefore(_startOfDay(start))) {
      out[PromoField.validUntil] = 'app.events.promo-form.errors.end-before';
    } else if (!isEdit && end != null && _endOfDay(end).isBefore(now)) {
      out[PromoField.validUntil] = 'app.events.promo-form.errors.end-past';
    }
    return out;
  }

  bool canSubmit(DateTime now) => isComplete && errors(now).isEmpty;

  /// Promotion à écrire ; son `toFields()` dérive `badge` et `validityLabel` pour l'app client.
  ProPromotion toPromotion({String? imageUrl}) => ProPromotion(
        title: title.trim(),
        discountType: type,
        discountValue: hasValue ? valueNumber! : 0,
        minPurchase: hasMinPurchase ? (minPurchaseNumber ?? 0) : 0,
        startAt: _startOfDay(startAt!),
        validUntil: _endOfDay(validUntil!),
        description: description.trim(),
        image: imageUrl ?? this.imageUrl,
      );

  /// Même contenu (pour la modale p-095 : quitter un formulaire modifié).
  bool sameAs(PromoDraft o) =>
      title == o.title &&
      description == o.description &&
      value == o.value &&
      minPurchase == o.minPurchase &&
      type == o.type &&
      startAt == o.startAt &&
      validUntil == o.validUntil &&
      newImage?.path == o.newImage?.path;
}

const _kNumberError = 'app.events.promo-form.errors.number';

double? _num(String s) => double.tryParse(s.trim().replaceAll(',', '.'));
DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime? _day(DateTime? d) => d == null ? null : _startOfDay(d);
DateTime _endOfDay(DateTime d) => DateTime(d.year, d.month, d.day, 23, 59, 59);

/// « 30 », « 10,5 » : la saisie française, jamais « 30.0 ».
String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toString().replaceAll('.', ',');
