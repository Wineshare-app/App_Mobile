import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iconsax/iconsax.dart';

void main() {
  Color titleColor(WidgetTester tester) => tester.widget<Text>(find.text('Caméra indisponible')).style!.color!;

  testWidgets('titre : couleur du texte par défaut (fond clair)', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: WsEmptyState(icon: Iconsax.camera_slash, title: 'Caméra indisponible', message: 'Autorisez l\'accès.'))));
    expect(titleColor(tester), WsColor.text);
  });

  testWidgets('titre : couleur imposée pour un fond sombre (écran caméra, bleu marine illisible sur noir)', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: WsEmptyState(icon: Iconsax.camera_slash, title: 'Caméra indisponible', message: 'Autorisez l\'accès.', titleColor: WsColor.white)),
    ));
    expect(titleColor(tester), WsColor.white);
  });
}
