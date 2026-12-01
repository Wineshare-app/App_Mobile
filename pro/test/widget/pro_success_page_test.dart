import 'dart:convert';
import 'dart:io';

// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/view/page/pro_success_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

void main() {
  setUpAll(_loadFr);

  testWidgets('titre, message et « Terminer »', (tester) async {
    const message = 'Votre évènement a bien été modifié et les participants ont été informés des changements importants.';
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: ProSuccessPage(title: 'Évènement modifié', message: message))));

    expect(find.text('Évènement modifié'), findsOneWidget);
    expect(find.text(message), findsOneWidget);
    expect(find.text('Terminer'), findsOneWidget);
  });
}
