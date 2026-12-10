import 'package:flutter_test/flutter_test.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:wineshare_pro/repository/premium_gateway.dart';

// Produits du store tels que le SDK les rend, construits à la main : jamais le vrai SDK ni le réseau.

StoreProduct _product({IntroductoryPrice? intro, SubscriptionOption? option, String price = '46,80 €'}) =>
    StoreProduct('wineshare_pro_standard', '', 'Standard', 46.8, price, 'EUR', introductoryPrice: intro, defaultOption: option);

Package _package(String id, PackageType type, StoreProduct product) =>
    Package(id, type, product, const PresentedOfferingContext('default', null, null));

/// Option Google Play dont la phase gratuite dure [value] [unit] ([cycles] fois).
SubscriptionOption _optionWithFreePhase(PeriodUnit unit, int value, {int? cycles = 1}) => SubscriptionOption(
      'base',
      'wineshare_pro_standard',
      'wineshare_pro_standard',
      const [],
      const [],
      true,
      null,
      false,
      null,
      PricingPhase(Period(unit, value, 'P$value'), RecurrenceMode.finiteRecurring, cycles, const Price('0,00 €', 0, 'EUR'), OfferPaymentMode.freeTrial),
      null,
      null,
      null,
    );

String? _describe(PremiumTrial? t) => t == null ? null : '${t.count} ${t.unit.name}';

void main() {
  group('premiumTrialOf : la période gratuite vient du produit du store', () {
    test('produit sans introduction ni phase gratuite (Test Store) : pas d’essai', () {
      expect(premiumTrialOf(_product()), isNull);
    });

    test('introduction à 0 € (App Store) : sa durée, dérivée du produit', () {
      expect(_describe(premiumTrialOf(_product(intro: const IntroductoryPrice(0, '0,00 €', 'P1W', 1, PeriodUnit.week, 1)))), '1 week');
      expect(_describe(premiumTrialOf(_product(intro: const IntroductoryPrice(0, '0,00 €', 'P3D', 1, PeriodUnit.day, 3)))), '3 day');
    });

    test('introduction répétée : durée de la période × cycles', () {
      expect(_describe(premiumTrialOf(_product(intro: const IntroductoryPrice(0, '0,00 €', 'P1M', 3, PeriodUnit.month, 1)))), '3 month');
    });

    test('introduction PAYANTE : ce n’est pas une période gratuite', () {
      expect(premiumTrialOf(_product(intro: const IntroductoryPrice(0.99, '0,99 €', 'P1M', 1, PeriodUnit.month, 1))), isNull);
    });

    test('phase gratuite de l’option par défaut (Google Play) : sa durée', () {
      expect(_describe(premiumTrialOf(_product(option: _optionWithFreePhase(PeriodUnit.day, 30)))), '30 day');
      expect(_describe(premiumTrialOf(_product(option: _optionWithFreePhase(PeriodUnit.week, 1, cycles: null)))), '1 week');
    });

    test('la phase gratuite prime sur l’introduction', () {
      final product = _product(
        intro: const IntroductoryPrice(0, '0,00 €', 'P1W', 1, PeriodUnit.week, 1),
        option: _optionWithFreePhase(PeriodUnit.day, 30),
      );
      expect(_describe(premiumTrialOf(product)), '30 day');
    });

    test('unité ou durée inconnue : pas d’essai plutôt qu’un libellé faux', () {
      expect(premiumTrialOf(_product(intro: const IntroductoryPrice(0, '0,00 €', 'P1X', 1, PeriodUnit.unknown, 1))), isNull);
      expect(premiumTrialOf(_product(intro: const IntroductoryPrice(0, '0,00 €', 'P0D', 1, PeriodUnit.day, 0))), isNull);
    });
  });

  group('premiumPlansOf : les formules de l’offre courante', () {
    final monthly = _package(r'$rc_monthly', PackageType.monthly, _product(price: '46,80 €'));
    final annual = _package(r'$rc_annual', PackageType.annual, _product(price: '468,00 €'));
    final founder = _package(r'$rc_custom_founder', PackageType.custom, _product(price: '34,80 €'));
    final other = _package(r'$rc_weekly', PackageType.weekly, _product(price: '9,99 €'));

    Offering offering(List<Package> packages) => Offering('default', '', const {}, packages);

    test('pas d’offre courante : aucune formule', () {
      expect(premiumPlansOf(null), isEmpty);
    });

    test('offre sans package connu : aucune formule', () {
      expect(premiumPlansOf(offering([other])), isEmpty);
    });

    test('Fondateur, mensuel puis annuel, quel que soit l’ordre de l’offre ; un package inconnu est ignoré', () {
      final plans = premiumPlansOf(offering([annual, other, monthly, founder]));

      expect(plans.map((p) => p.kind), [PremiumPlanKind.founder, PremiumPlanKind.monthly, PremiumPlanKind.annual]);
      expect(plans.map((p) => p.priceString), ['34,80 €', '46,80 €', '468,00 €']);
    });

    test('une formule absente de l’offre n’est pas proposée', () {
      expect(premiumPlansOf(offering([monthly])).map((p) => p.kind), [PremiumPlanKind.monthly]);
    });

    test('l’essai de chaque formule vient de son propre produit', () {
      final withTrial = _package(r'$rc_annual', PackageType.annual, _product(intro: const IntroductoryPrice(0, '0,00 €', 'P1M', 1, PeriodUnit.month, 1)));
      final plans = premiumPlansOf(offering([monthly, withTrial]));

      expect(_describe(plans[0].trial), isNull);
      expect(_describe(plans[1].trial), '1 month');
    });

    test('les identifiants de package sont ceux de l’offre RevenueCat', () {
      expect(PremiumPlanKind.values.map((k) => k.packageId), [r'$rc_custom_founder', r'$rc_monthly', r'$rc_annual']);
    });
  });
}
