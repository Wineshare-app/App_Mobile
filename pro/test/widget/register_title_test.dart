import 'dart:convert';
import 'dart:io';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:easy_localization/src/localization.dart'; // ignore: implementation_imports
import 'package:easy_localization/src/translations.dart'; // ignore: implementation_imports
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/config/skeleton_config.dart';

void main() {
  setUpAll(() => Localization.load(
        const Locale('fr', 'FR'),
        translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
      ));

  testWidgets('titre d\'inscription : titre du paquet puis message sur l\'adresse e-mail réservée au pro', (tester) async {
    final builder = initSkeletonAppConfig().authentificationConfig.registerPageTitleBuilder;
    expect(builder, isNotNull);

    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: Scaffold(body: Consumer(builder: (context, ref, _) => builder!(context, ref)))),
    ));

    final title = find.text('Créez un compte');
    final notice = find.text('Cette adresse e-mail sera réservée à votre compte professionnel : vous ne pourrez pas l\'utiliser pour un compte particulier.');
    expect(title, findsOneWidget);
    expect(notice, findsOneWidget);
    expect(tester.getTopLeft(notice).dy, greaterThan(tester.getBottomLeft(title).dy));
    // Message secondaire : plus petit que le titre.
    expect(tester.widget<Text>(notice).style!.fontSize, lessThan(tester.widget<Text>(title).style!.fontSize!));
  });

  testWidgets('titre d\'inscription : centré dans la largeur comme celui du paquet, au style du paquet', (tester) async {
    // Message court : le centrage ne doit pas dépendre de la largeur du texte le plus large.
    final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
    ((fr['app'] as Map<String, dynamic>)['auth'] as Map<String, dynamic>)['register-email-notice'] = 'Court';
    Localization.load(const Locale('fr', 'FR'), translations: Translations(fr));
    addTearDown(() => Localization.load(
          const Locale('fr', 'FR'),
          translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
        ));
    final builder = initSkeletonAppConfig().authentificationConfig.registerPageTitleBuilder!;

    // Même parent que le paquet : une Column alignée au début, dans une largeur fixe.
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              child: Consumer(builder: (context, ref, _) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [builder(context, ref)])),
            ),
          ),
        ),
      ),
    ));

    final title = find.text('Créez un compte');
    expect(find.text('Court'), findsOneWidget);
    expect(tester.getCenter(title).dx, closeTo(200, 0.5));
    final style = tester.widget<Text>(title).style!;
    expect(style.fontSize, DefaultAppStyle.darkBlue(23).fontSize);
    expect(style.color, DefaultAppStyle.darkBlue(23).color);
    expect(style.fontWeight, DefaultAppStyle.darkBlue(23).fontWeight);
  });
}
