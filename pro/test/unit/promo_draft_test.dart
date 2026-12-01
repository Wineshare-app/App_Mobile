import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/promo_draft.dart';
import 'package:wineshare_pro/model/pro_promotion.dart';

final _now = DateTime(2026, 9, 23, 10);
final _today = DateTime(2026, 9, 23);

PromoDraft _percent() => PromoDraft(title: '-30% sur les vins nature', type: PromoDiscountType.percent, value: '30', startAt: _today, validUntil: DateTime(2026, 10, 31));

void main() {
  test('création : début = aujourd\'hui, type pourcentage', () {
    final d = PromoDraft.fromPromotion(null, today: _today);
    expect(d.startAt, _today);
    expect(d.type, PromoDiscountType.percent);
    expect(d.isEdit, isFalse);
  });

  test('pourcentage complet : publiable ; > 100 refusé ; 0 refusé', () {
    expect(_percent().canSubmit(_now), isTrue);
    expect(_percent().copyWith(value: '120').errors(_now)[PromoField.value], 'app.events.promo-form.errors.percent');
    expect(_percent().copyWith(value: '0').errors(_now)[PromoField.value], 'app.events.promo-form.errors.value');
  });

  test('2 + 1 offert : ni valeur ni seuil exigés', () {
    final d = PromoDraft(title: '2 bouteilles = 1 offerte', type: PromoDiscountType.twoPlusOne, startAt: _today, validUntil: DateTime(2026, 10, 31));
    expect(d.canSubmit(_now), isTrue);
    expect(d.toPromotion().discountValue, 0);
    expect(d.toPromotion().badge, '2+1');
  });

  test('montant fixe : seuil facultatif, négatif refusé, virgule acceptée', () {
    final d = PromoDraft(title: '10 €', type: PromoDiscountType.amount, value: '10,5', minPurchase: '25', startAt: _today, validUntil: DateTime(2026, 10, 31));
    expect(d.canSubmit(_now), isTrue);
    expect(d.toPromotion().discountValue, 10.5);
    expect(d.toPromotion().minPurchase, 25);
    expect(d.copyWith(minPurchase: '-3').errors(_now)[PromoField.minPurchase], 'app.events.promo-form.errors.min-purchase');
  });

  test('dates : fin avant le début refusée ; fin passée refusée à la création seulement', () {
    expect(_percent().copyWith(validUntil: DateTime(2026, 9, 1)).errors(_now)[PromoField.validUntil], 'app.events.promo-form.errors.end-before');
    final ended = PromoDraft(title: 'x', type: PromoDiscountType.percent, value: '10', startAt: DateTime(2026, 9, 1), validUntil: DateTime(2026, 9, 20));
    expect(ended.errors(_now)[PromoField.validUntil], 'app.events.promo-form.errors.end-past');
  });

  test('toPromotion : début à 0 h, fin à 23:59:59 (valable toute la journée)', () {
    final p = _percent().toPromotion();
    expect(p.startAt, DateTime(2026, 9, 23));
    expect(p.validUntil, DateTime(2026, 10, 31, 23, 59, 59));
    expect(p.badge, '-30%');
  });

  test('fromPromotion : type inconnu du seed → pourcentage à ressaisir', () {
    final d = PromoDraft.fromPromotion(const ProPromotion(id: 'p1', title: 'Seed', storedBadge: '-30%'), today: _today);
    expect(d.isEdit, isTrue);
    expect(d.type, PromoDiscountType.percent);
    expect(d.value, '');
  });

  test('nombre illisible : message sous la valeur ou le seuil, vide = pas de message', () {
    const number = 'app.events.promo-form.errors.number';
    expect(_percent().copyWith(value: '1,2,3').errors(_now)[PromoField.value], number);
    expect(_percent().copyWith(value: ',').errors(_now)[PromoField.value], number);
    expect(_percent().copyWith(value: '').errors(_now)[PromoField.value], isNull);
    final amount = _percent().copyWith(type: PromoDiscountType.amount, value: '10');
    expect(amount.copyWith(minPurchase: ',').errors(_now)[PromoField.minPurchase], number);
    expect(amount.errors(_now)[PromoField.minPurchase], isNull);
  });

  test('dates au jour près : la fin relue à 23:59:59 puis rechoisie au sélecteur ne marque pas le formulaire modifié', () {
    final initial = PromoDraft.fromPromotion(
      ProPromotion(id: 'p1', title: 'x', discountType: PromoDiscountType.percent, discountValue: 30, startAt: DateTime(2026, 10, 1, 8), validUntil: DateTime(2026, 10, 31, 23, 59, 59)),
      today: _today,
    );
    expect(initial.startAt, DateTime(2026, 10, 1));
    expect(initial.validUntil, DateTime(2026, 10, 31));
    expect(initial.copyWith(validUntil: DateTime(2026, 10, 31)).sameAs(initial), isTrue);
    expect(initial.copyWith(startAt: DateTime(2026, 10, 2, 14, 30)).startAt, DateTime(2026, 10, 2));
  });
}
