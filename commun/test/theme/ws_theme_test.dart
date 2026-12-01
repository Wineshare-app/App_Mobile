import 'package:commun/commun.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// CDC p.5 : « une seule valeur d'animation de transition ». Le thème est partagé par le client et le pro : une page poussée
/// glisse (avec l'effet de parallaxe de la page dessous) sur Android comme sur iOS, au lieu du retour prédictif d'Android.
void main() {
  test('la même transition de page sur Android et sur iOS : le glissement Cupertino', () {
    final builders = buildWsAppTheme().themeData!.pageTransitionsTheme.builders;
    expect(builders[TargetPlatform.android], isA<CupertinoPageTransitionsBuilder>());
    expect(builders[TargetPlatform.iOS], isA<CupertinoPageTransitionsBuilder>());
  });

  testWidgets("sur Android, pousser une page joue le glissement Cupertino (et non le retour prédictif d'Android)", (tester) async {
    final theme = buildWsAppTheme().themeData!.copyWith(platform: TargetPlatform.android);
    await tester.pumpWidget(MaterialApp(
      theme: theme,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const Text('seconde page'))),
          child: const Text('ouvrir'),
        ),
      ),
    ));

    await tester.tap(find.text('ouvrir'));
    await tester.pump(const Duration(milliseconds: 100)); // en pleine transition

    expect(find.byType(CupertinoPageTransition), findsWidgets);
  });
}
