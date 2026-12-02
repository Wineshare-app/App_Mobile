import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

/// Entitlement RevenueCat de l'offre pro (même nom que côté serveur).
const kPremiumEntitlement = 'premium';

/// Ce que la page et les gardes retiennent de l'abonnement : actif ou non, et où le gérer (store).
class PremiumInfo {
  final bool active;
  final String? manageUrl;
  const PremiumInfo({this.active = false, this.manageUrl});

  static const none = PremiumInfo();

  factory PremiumInfo.fromCustomerInfo(CustomerInfo info) =>
      PremiumInfo(active: info.entitlements.active.containsKey(kPremiumEntitlement), manageUrl: info.managementURL);
}

/// Formules de l'offre courante RevenueCat, dans l'ordre d'affichage. [packageId] est l'identifiant du package
/// dans le tableau de bord RevenueCat ; l'entitlement reste `premium` pour les trois.
enum PremiumPlanKind {
  founder(r'$rc_custom_founder'),
  monthly(r'$rc_monthly'),
  annual(r'$rc_annual');

  final String packageId;
  const PremiumPlanKind(this.packageId);
}

enum PremiumTrialUnit { day, week, month, year }

/// Période gratuite d'introduction déclarée par le produit du store : [count] [unit] (7 jours, 1 mois…).
class PremiumTrial {
  final PremiumTrialUnit unit;
  final int count;
  const PremiumTrial(this.unit, this.count);
}

/// Une formule telle que le store la propose : [priceString] est la chaîne du store (« 46,80 € »), [trial] la période
/// gratuite que le produit déclare réellement (`null` = aucun essai : aucun libellé d'essai à afficher).
class PremiumPlan {
  final PremiumPlanKind kind;
  final String priceString;
  final PremiumTrial? trial;
  const PremiumPlan(this.kind, this.priceString, {this.trial});
}

PremiumTrialUnit? _trialUnit(PeriodUnit unit) => switch (unit) {
      PeriodUnit.day => PremiumTrialUnit.day,
      PeriodUnit.week => PremiumTrialUnit.week,
      PeriodUnit.month => PremiumTrialUnit.month,
      PeriodUnit.year => PremiumTrialUnit.year,
      PeriodUnit.unknown => null,
    };

/// Période gratuite d'un produit : la phase gratuite de l'option par défaut (Google Play), sinon l'introduction à
/// 0 € (App Store). La durée est celle du produit, jamais écrite en dur ; une introduction payante, une unité ou une
/// durée inconnue ne donnent pas d'essai. Le Test Store n'en déclare aucun.
PremiumTrial? premiumTrialOf(StoreProduct product) {
  final free = product.defaultOption?.freePhase;
  final period = free?.billingPeriod;
  final intro = product.introductoryPrice;
  final (unit, count) = free != null && period != null
      ? (_trialUnit(period.unit), period.value * (free.billingCycleCount ?? 1))
      : intro != null && intro.price == 0
          ? (_trialUnit(intro.periodUnit), intro.periodNumberOfUnits * intro.cycles)
          : (null, 0);
  return unit == null || count <= 0 ? null : PremiumTrial(unit, count);
}

/// Les formules présentes dans [offering], dans l'ordre de [PremiumPlanKind] ; un package absent n'a pas de formule.
List<PremiumPlan> premiumPlansOf(Offering? offering) => [
      for (final kind in PremiumPlanKind.values)
        if (offering?.getPackage(kind.packageId) case final package?)
          PremiumPlan(kind, package.storeProduct.priceString, trial: premiumTrialOf(package.storeProduct)),
    ];

/// Couture entre l'app et RevenueCat : tout ce que l'app demande au SDK passe ici, les tests la remplacent
/// (`premiumGatewayProvider`), jamais le vrai SDK ni le réseau.
abstract class PremiumGateway {
  /// `false` sans clé RevenueCat (ou si la configuration a échoué) : ni offre, ni achat, ni état.
  bool get available;

  /// Dernier état connu de l'abonnement, puis chaque changement (achat, restauration, expiration, compte).
  Stream<PremiumInfo> get info;

  Future<void> logIn(String uid);
  Future<void> logOut();

  /// Les formules de l'offre courante (Fondateur, mensuel, annuel), vide si le store n'en propose aucune.
  Future<List<PremiumPlan>> plans();

  /// Achète le package de [plan]. `true` = abonné ; `false` = annulé par l'utilisateur (rien à signaler). Toute autre
  /// erreur est levée.
  Future<bool> purchase(PremiumPlan plan);

  Future<PremiumInfo> restore();

  /// Pourquoi aucune formule n'est proposée (clé absente, erreur du SDK, offre « Current » absente, packages aux
  /// mauvais identifiants), en une phrase ; `null` si des formules existent. Affiché sous « Souscrire » pour dépanner.
  Future<String?> diagnose();
}

/// Aligne l'identité RevenueCat sur le compte Firebase : `logIn(uid)` à la connexion (y compris quand la session
/// est restaurée au lancement), `logOut()` à la déconnexion et à la suppression du compte. Les événements sont
/// traités un par un, et une erreur du SDK est journalisée sans couper le flux.
StreamSubscription<void> syncPremiumIdentity(Stream<String?> uids, PremiumGateway gateway) => uids.distinct().asyncMap((uid) async {
      try {
        await (uid == null ? gateway.logOut() : gateway.logIn(uid));
      } catch (e, st) {
        debugPrint('identité RevenueCat non alignée: $e\n$st');
      }
    }).listen((_) {});

/// Le vrai SDK. Éteint tant que [configure] n'a pas reçu une clé : sans `--dart-define=RC_API_KEY_ANDROID` /
/// `RC_API_KEY_IOS`, [available] reste faux et rien n'est appelé (build sans clé sûre).
class RevenueCatGateway implements PremiumGateway {
  RevenueCatGateway._();
  static final instance = RevenueCatGateway._();

  static const _androidKey = String.fromEnvironment('RC_API_KEY_ANDROID');
  static const _iosKey = String.fromEnvironment('RC_API_KEY_IOS');

  bool _configured = false;
  PremiumInfo? _last;
  final _changes = StreamController<PremiumInfo>.broadcast();

  @override
  bool get available => _configured;

  /// À appeler une fois au démarrage. [uid] = compte déjà connecté (session restaurée) : le SDK démarre
  /// directement sous son identité, sans passer par un client anonyme.
  Future<void> configure({String? uid}) async {
    final key = Platform.isIOS ? _iosKey : _androidKey;
    // Une clé du Test Store (préfixe `test_`) simule les achats : elle n'est prise en compte qu'en debug et en profile.
    if (key.isEmpty || (kReleaseMode && key.startsWith('test_'))) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key)..appUserID = uid);
      Purchases.addCustomerInfoUpdateListener((info) => _emit(PremiumInfo.fromCustomerInfo(info)));
      _configured = true;
    } catch (e, st) {
      debugPrint('RevenueCat non configuré: $e\n$st');
    }
  }

  void _emit(PremiumInfo info) {
    _last = info;
    _changes.add(info);
  }

  @override
  Stream<PremiumInfo> get info => Stream.multi((c) {
        final last = _last;
        if (last != null) c.add(last);
        final sub = _changes.stream.listen(c.add);
        c.onCancel = sub.cancel;
      });

  @override
  Future<void> logIn(String uid) async {
    if (!_configured) return;
    _emit(PremiumInfo.fromCustomerInfo((await Purchases.logIn(uid)).customerInfo));
  }

  @override
  Future<void> logOut() async {
    // `logOut` lève sur un client anonyme (aucune session, lancement sans compte).
    if (!_configured || await Purchases.isAnonymous) return;
    _emit(PremiumInfo.fromCustomerInfo(await Purchases.logOut()));
  }

  @override
  Future<List<PremiumPlan>> plans() async {
    if (!_configured) return const [];
    return premiumPlansOf((await Purchases.getOfferings()).current);
  }

  @override
  Future<String?> diagnose() async {
    if (!_configured) return 'RevenueCat : clé absente de ce build (RC_API_KEY_${Platform.isIOS ? 'IOS' : 'ANDROID'}).';
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) {
        final all = offerings.all.keys.join(', ');
        return 'RevenueCat : aucune offre « Current ».${all.isEmpty ? ' Aucune offre renvoyée par le store.' : ' Offres reçues : $all.'}';
      }
      if (current.availablePackages.isEmpty) return 'RevenueCat : l'offre « ${current.identifier} » ne contient aucun produit disponible dans le store.';
      if (premiumPlansOf(current).isNotEmpty) return null;
      final found = current.availablePackages.map((p) => p.identifier).join(', ');
      final expected = PremiumPlanKind.values.map((k) => k.packageId).join(', ');
      return 'RevenueCat : packages reçus ($found) différents de ceux attendus ($expected).';
    } on PlatformException catch (e) {
      return 'RevenueCat : ${e.message ?? e.code} (code ${e.code}${e.details == null ? '' : ', ${e.details}'}).';
    } catch (e) {
      return 'RevenueCat : $e';
    }
  }

  @override
  Future<bool> purchase(PremiumPlan plan) async {
    final package = (await Purchases.getOfferings()).current?.getPackage(plan.kind.packageId);
    if (package == null) throw StateError('formule ${plan.kind.name} absente de l\'offre courante du store');
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _emit(PremiumInfo.fromCustomerInfo(result.customerInfo));
      return true;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) == PurchasesErrorCode.purchaseCancelledError) return false;
      rethrow;
    }
  }

  @override
  Future<PremiumInfo> restore() async {
    final info = PremiumInfo.fromCustomerInfo(await Purchases.restorePurchases());
    _emit(info);
    return info;
  }
}
