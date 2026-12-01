import 'dart:convert';
import 'dart:io';

// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/view/widget/pro_dialogs.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Un bouton « ouvrir » qui lance [open] et range son résultat dans [result].
/// `Button` (ui_kosmos) exige un ProviderScope ; le toast de « Voir l'offre » exige l'overlay EasyLoading.
Widget _host(Future<Object?> Function(BuildContext) open, List<Object?> result) => ProviderScope(
      child: MaterialApp(
        builder: EasyLoading.init(),
        home: Scaffold(
          body: Builder(builder: (ctx) => TextButton(onPressed: () async => result.add(await open(ctx)), child: const Text('ouvrir'))),
        ),
      ),
    );

Future<void> _open(WidgetTester tester, Future<Object?> Function(BuildContext) open, List<Object?> result) async {
  await tester.pumpWidget(_host(open, result));
  await tester.tap(find.text('ouvrir'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(_loadFr);

  // (ouvreur, titre exact, extrait exact du message, libellé de confirmation)
  final cases = <(String, Future<bool> Function(BuildContext), String, String, String)>[
    ('modifier un évènement', confirmEditEvent, 'Modifier l’évènement ?', 'Les utilisateurs seront informés des changements importants.', 'Modifier'),
    ('supprimer un évènement', confirmDeleteEvent, 'Supprimer l’évènement ?',
        'Cette action entraînera la perte de toutes les données associées à l’évènement. Les utilisateurs seront informés de l’annulation et seront recrédités si nécessaire.', 'Supprimer'),
    ('modifier une promotion', confirmEditPromotion, 'Modifier la promotion ?',
        'Les changements sur la promotion prendront effet immédiatement après que la modification soit soumise.', 'Modifier'),
    ('supprimer une promotion', confirmDeletePromotion, 'Supprimer la promotion ?',
        'Cette action entraînera la perte de toutes les données associées à la promotion.', 'Supprimer'),
    ('quitter un formulaire', confirmLeaveForm, 'Quitter sans enregistrer ?',
        'Le retour en arrière entraînera la perte des données saisies dans ce formulaire.', 'Continuer'),
  ];

  for (final (name, open, title, message, confirm) in cases) {
    testWidgets('$name : textes exacts, « Annuler » rend false', (tester) async {
      final result = <Object?>[];
      await _open(tester, open, result);
      expect(find.text(title), findsOneWidget);
      expect(find.text(message), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(result, [false]);
      expect(find.text(title), findsNothing);
    });

    testWidgets('$name : « $confirm » rend true', (tester) async {
      final result = <Object?>[];
      await _open(tester, open, result);
      await tester.tap(find.text(confirm));
      await tester.pumpAndSettle();
      expect(result, [true]);
    });
  }

  testWidgets('suppression d\'un évènement : la promesse de recrédit est affichée', (tester) async {
    await _open(tester, confirmDeleteEvent, []);
    expect(find.textContaining('seront recrédités si nécessaire'), findsOneWidget);
  });

  testWidgets('abonnement requis, évènements', (tester) async {
    final result = <Object?>[];
    await _open(tester, (ctx) => showPremiumRequired(ctx, events: true), result);
    expect(find.text('Abonnement requis'), findsOneWidget);
    expect(find.text('Malheureusement, vous avez épuisé vos 3 évènements. Pour en créer plus, vous devez passer à l’abonnement Premium.', findRichText: true),
        findsOneWidget);
    expect(find.text('Voir l’offre Premium'), findsOneWidget);
    // Boutons empilés (p-091) : « Voir l'offre » au-dessus d'« Annuler », même largeur.
    final see = tester.getRect(find.ancestor(of: find.text('Voir l’offre Premium'), matching: find.byType(Button)));
    final cancel = tester.getRect(find.ancestor(of: find.text('Annuler'), matching: find.byType(Button)));
    expect(see.bottom, lessThan(cancel.top));
    expect(see.width, cancel.width);

    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.text('Abonnement requis'), findsNothing);
    expect(result, hasLength(1));
  });

  testWidgets('abonnement requis, promotions', (tester) async {
    await _open(tester, (ctx) => showPremiumRequired(ctx, events: false), []);
    expect(find.text('Abonnement requis'), findsOneWidget);
    expect(find.text('Malheureusement, vous avez épuisé vos 3 promotions gratuites. Pour en créer plus, vous devez passer à l’abonnement Premium.', findRichText: true),
        findsOneWidget);
  });

  testWidgets('abonnement requis, photos de la galerie', (tester) async {
    await _open(tester, (ctx) => showPremiumRequired(ctx, messageKey: 'app.events.premium.photos'), []);
    expect(find.text('Abonnement requis'), findsOneWidget);
    expect(find.text('Malheureusement, la galerie de votre fiche est limitée à 1 photo. Pour en ajouter plus, vous devez passer à l’abonnement Premium.', findRichText: true),
        findsOneWidget);
    expect(find.text('Voir l’offre Premium'), findsOneWidget);
  });

  testWidgets('abonnement requis, réponse aux avis', (tester) async {
    await _open(tester, (ctx) => showPremiumRequired(ctx, messageKey: 'app.events.premium.reviews'), []);
    expect(find.text('Abonnement requis'), findsOneWidget);
    expect(find.text('Malheureusement, répondre aux avis est réservé aux abonnés. Pour répondre à vos clients, vous devez passer à l’abonnement Premium.', findRichText: true),
        findsOneWidget);
  });
}
