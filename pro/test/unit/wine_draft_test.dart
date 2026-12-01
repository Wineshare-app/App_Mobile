import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/wine_draft.dart';
import 'package:wineshare_pro/model/wine_entry.dart';

void main() {
  const complete = WineDraft(name: 'Margaux', glassPrice: '12', region: 'Bordeaux', country: 'FR');

  test('complet avec un seul prix', () {
    expect(complete.canSubmit, isTrue);
    expect(complete.copyWith(glassPrice: '', bottlePrice: '60').canSubmit, isTrue);
  });

  test('aucun prix : incomplet, message seulement après saisie d\'un prix', () {
    final none = complete.copyWith(glassPrice: '');
    expect(none.canSubmit, isFalse);
    expect(none.errors[WineField.prices], isNull);
    expect(none.copyWith(pricesTouched: true).errors[WineField.prices], 'app.wines.form.errors.prices');
  });

  test('prix illisible ou non positif', () {
    expect(complete.copyWith(glassPrice: '0').errors[WineField.glassPrice], 'app.wines.form.errors.price');
    expect(complete.copyWith(bottlePrice: 'abc').errors[WineField.bottlePrice], 'app.wines.form.errors.price');
    expect(complete.copyWith(glassPrice: '12,5').glass, 12.5);
  });

  test('intitulé et région requis', () {
    expect(complete.copyWith(name: '  ').canSubmit, isFalse);
    expect(complete.copyWith(region: '').canSubmit, isFalse);
  });

  test('toFields : région composée, prix vidé → null (efface en modification)', () {
    final f = complete.copyWith(appellation: 'Margaux AOC').toFields();
    expect(f['region'], 'Bordeaux, France');
    expect(f['country'], 'FR');
    expect(f['glassPrice'], 12);
    expect(f.containsKey('bottlePrice'), isTrue);
    expect(f['bottlePrice'], isNull);
    expect(f.containsKey('image'), isFalse);
  });

  test('suggestion : lie le vin et préremplit seulement les champs vides', () {
    const w = WineModel(id: 'margaux', name: 'Château Margaux 2018', region: 'Bordeaux, France', appellation: 'Margaux AOC', country: 'FR', image: 'https://img');
    final d = const WineDraft(appellation: 'Déjà saisi').linkTo(w);
    expect(d.wineId, 'margaux');
    expect(d.name, 'Château Margaux 2018');
    expect(d.region, 'Bordeaux');
    expect(d.appellation, 'Déjà saisi');
    expect(d.imageUrl, 'https://img');
    expect(d.withName('Château Margaux 2019').wineId, isNull); // retaper délie
  });

  test('suggestion d\'un vin « Autre » : le pays vide est repris, ni drapeau ni suffixe', () {
    const w = WineModel(id: 'tokaji', name: 'Tokaji Aszú', region: 'Tokaj');
    final d = const WineDraft().linkTo(w);
    expect(d.country, '');
    expect(d.toFields()['region'], 'Tokaj');
    expect(d.toFields()['country'], '');
    expect(const WineDraft(region: 'Toscane', country: 'IT').linkTo(w).country, 'IT'); // région déjà saisie : pays gardé
  });

  test('fromEntry : région décomposée, modification garde son vin', () {
    const e = WineEntry(id: 'e1', wineId: 'w1', name: 'Margaux', region: 'Bordeaux, France', country: 'FR', glassPrice: 12, rank: 0);
    final d = WineDraft.fromEntry(e);
    expect(d.region, 'Bordeaux');
    expect(d.glassPrice, '12');
    expect(d.isEdit, isTrue);
    expect(d.withName('Margaux bis').wineId, 'w1');
    expect(d.sameAs(WineDraft.fromEntry(e)), isTrue);
  });

  test('photo retirée : modifie le brouillon, efface l\'image en modification seulement', () {
    const e = WineEntry(id: 'e1', wineId: 'w1', name: 'Margaux', region: 'Bordeaux, France', country: 'FR', glassPrice: 12, image: 'https://img', rank: 0);
    final d = WineDraft.fromEntry(e).withoutImage();
    expect(d.imageUrl, isNull);
    expect(d.sameAs(WineDraft.fromEntry(e)), isFalse);
    expect(d.toFields().containsKey('image'), isTrue);
    expect(d.toFields()['image'], isNull);
    expect(complete.withoutImage().toFields().containsKey('image'), isFalse);
  });

  test('prix NaN, Infinity, 1e999 : erreur de prix, canSubmit faux', () {
    for (final v in ['NaN', 'Infinity', '-Infinity', '1e999']) {
      final d = WineDraft(name: 'A', region: 'X', glassPrice: v);
      expect(d.glass, isNull, reason: v);
      expect(d.errors.containsKey(WineField.glassPrice), isTrue, reason: v);
      expect(d.canSubmit, isFalse, reason: v);
      expect(WineDraft(name: 'A', region: 'X', glassPrice: '9', bottlePrice: v).canSubmit, isFalse, reason: v);
    }
  });
}
