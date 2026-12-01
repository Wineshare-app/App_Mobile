import 'package:cloud_firestore/cloud_firestore.dart';

/// Type de réduction saisi au formulaire (3 chips de la maquette).
/// `unknown` absorbe l'absence du champ : **aucun document du seed ne porte `discountType`**,
/// ils n'ont qu'un `badge` déjà formaté. Une valeur inattendue ne doit jamais faire lever.
enum PromoDiscountType {
  /// « -30% »
  percent,

  /// « 10 € » à partir d'un seuil d'achat optionnel.
  amount,

  /// « 2+1 » : ni valeur ni seuil.
  twoPlusOne,
  unknown;

  static PromoDiscountType parse(Object? v) => values.firstWhere((t) => t.name == v, orElse: () => unknown);
}

/// Statut de la pastille de la carte, **dérivé des dates** : ni le modèle de `commun` ni le seed
/// ne portent de champ `status`, et un statut stocké se périmerait tout seul en base.
/// `expired` n'est pas dans la maquette (elle ne dessine que « Programmée » et « Active ») mais
/// les trois promotions du seed sont déjà expirées : afficher « Active » serait un mensonge.
enum PromoStatus { scheduled, active, expired }

/// `promotions/{id}` vue par l'app pro — celle qui écrit le document, donc celle qui connaît
/// le type de réduction. `PromotionModel` de `commun` ne déclare que ce que l'app client affiche
/// (`badge` et `validityLabel` déjà formatés) : les deux modèles lisent la même collection.
///
/// `badge` et `validityLabel` sont **dérivés** ici et écrits par [toFields] : il n'y a pas de champ
/// « badge » au formulaire, mais la carte client (`WsPromoCard`) lit la chaîne stockée telle quelle.
///
/// Classe simple : un seul usage, dans une seule app.
class ProPromotion {
  final String id;
  final String title;
  final PromoDiscountType discountType;

  /// 30 pour « -30% », 10 pour « 10 € », ignorée pour « 2+1 ».
  final double discountValue;

  /// Seuil « à partir de X € d'achat » ; 0 quand il n'y en a pas.
  final double minPurchase;
  final DateTime? startAt;
  final DateTime? validUntil;
  final String description;
  final String? image;
  final String establishmentId;

  /// Badge tel qu'il est STOCKÉ en base. Sert de repli d'affichage pour les documents du seed, qui
  /// n'ont pas de `discountType` : sans lui leur pastille rouge resterait vide à l'écran.
  /// Jamais réécrit tel quel — [toFields] écrit toujours le badge dérivé.
  final String storedBadge;

  const ProPromotion({
    this.id = '',
    this.title = '',
    this.discountType = PromoDiscountType.unknown,
    this.discountValue = 0,
    this.minPurchase = 0,
    this.startAt,
    this.validUntil,
    this.description = '',
    this.image,
    this.establishmentId = '',
    this.storedBadge = '',
  });

  factory ProPromotion.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) => ProPromotion.fromMap(doc.id, doc.data() ?? const {});

  /// Lecture tolérante : chaque champ peut manquer ou avoir le mauvais type sans faire lever.
  /// Les documents du seed n'ont ni `discountType`, ni `discountValue`, ni `minPurchase`, ni `startAt`.
  factory ProPromotion.fromMap(String id, Map<String, dynamic> data) => ProPromotion(
        id: id,
        title: _str(data['title']),
        discountType: PromoDiscountType.parse(data['discountType']),
        discountValue: _double(data['discountValue']),
        minPurchase: _double(data['minPurchase']),
        startAt: _date(data['startAt']),
        validUntil: _date(data['validUntil']),
        description: _str(data['description']),
        image: _image(data['image']),
        establishmentId: _str(data['establishmentId']),
        storedBadge: _str(data['badge']),
      );

  /// Champs écrits en base, `badge` et `validityLabel` dérivés compris (la carte client les lit
  /// tels quels). Ni `id` ni `establishmentId` : le premier est l'id du document, le second n'est
  /// écrit qu'à la création — les deux sont hors liste blanche du repository.
  /// Les champs absents ne sont PAS émis : `updateFields` fait un `update` par champs, donc émettre
  /// `null` ou `''` EFFACE en base. Un `toFields()` inconditionnel appliqué au document du seed vidait
  /// `validUntil` et `validityLabel` — la fiche client perdait sa ligne de validité, exactement le
  /// sinistre que la liste blanche ne peut pas attraper (ces deux clés y figurent légitimement).
  /// Effacer une image se fait par un `updateFields(id, {'image': null})` explicite, jamais par omission.
  Map<String, dynamic> toFields() => {
        'title': title,
        'discountType': discountType.name,
        'discountValue': discountValue,
        'minPurchase': minPurchase,
        if (startAt != null) 'startAt': startAt,
        if (validUntil != null) 'validUntil': validUntil,
        'description': description,
        if (image != null) 'image': image,
        if (badge.isNotEmpty) 'badge': badge,
        if (validityLabel.isNotEmpty) 'validityLabel': validityLabel,
      };

  /// Pastille rouge de la carte : « -30% », « 10 € », « 2+1 ». Vide tant que le type est inconnu
  /// (cas des documents du seed, qui portent un `badge` stocké que rien ne réécrit ici).
  String get badge => switch (discountType) {
        PromoDiscountType.percent => '-${_fmt(discountValue)}%',
        PromoDiscountType.amount => '${_fmt(discountValue)} €',
        PromoDiscountType.twoPlusOne => '2+1',
        PromoDiscountType.unknown => storedBadge,
      };

  /// « Valable jusqu'au 30 juin », l'année en plus quand elle diffère de l'année courante.
  /// Chaîne dénormalisée écrite en base pour l'app client, donc du français en dur et pas une clé
  /// de traduction : une clé serait résolue à l'écriture, avec la locale du pro, et figée en base.
  String get validityLabel {
    final d = validUntil;
    if (d == null) return '';
    final day = d.day == 1 ? '1er' : '${d.day}';
    final year = d.year == DateTime.now().year ? '' : ' ${d.year}';
    return 'Valable jusqu\'au $day ${_kMonths[d.month - 1]}$year';
  }

  /// Statut dérivé. L'expiration l'emporte sur la programmation : un document dont les deux dates
  /// sont incohérentes est expiré, pas à venir.
  PromoStatus status(DateTime now) {
    if (validUntil != null && now.isAfter(validUntil!)) return PromoStatus.expired;
    if (startAt != null && now.isBefore(startAt!)) return PromoStatus.scheduled;
    return PromoStatus.active;
  }
}

const _kMonths = ['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'];

String _str(Object? v) => v is String ? v : '';
String? _image(Object? v) => v is String && v.isNotEmpty ? v : null;
double _double(Object? v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
DateTime? _date(Object? v) => switch (v) { Timestamp t => t.toDate(), DateTime d => d, _ => null };

/// « 30 », « 10,5 » — jamais « 30.0 » dans une pastille.
String _fmt(double v) => v == v.roundToDouble() ? '${v.toInt()}' : v.toString().replaceAll('.', ',');
