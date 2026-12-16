import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/view/widget/invite_card.dart';

import 'explore_fixtures.dart' show loadFrenchTranslations;

void main() {
  setUpAll(() async {
    loadFrenchTranslations();
    // La vraie police : avec celle des tests (carrés pleins), la mise en page mesurée ne serait pas la bonne.
    final poppins = FontLoader('Poppins');
    for (final weight in ['Regular', 'SemiBold', 'Bold']) {
      poppins.addFont(File('assets/fonts/Poppins-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await poppins.load();
  });

  Future<void> pump(WidgetTester tester, String code, [Key? key]) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: RepaintBoundary(key: key, child: InviteCard(code: code))))));
  }

  testWidgets('avec code : titre, code de parrainage, adresse du site', (tester) async {
    await pump(tester, 'FFXSLN');
    expect(find.textContaining('Rejoins-moi', findRichText: true), findsOneWidget);
    expect(find.text('FFXSLN'), findsOneWidget);
    expect(find.text('MON CODE DE PARRAINAGE'), findsOneWidget);
    expect(find.text('wineshare.fr'), findsOneWidget);
    expect(tester.takeException(), isNull); // aucun débordement
  });

  testWidgets('sans code : aucun bloc parrainage', (tester) async {
    await pump(tester, '');
    expect(find.text('MON CODE DE PARRAINAGE'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('image partagée : 1080 × 1350', (tester) async {
    final key = GlobalKey();
    await pump(tester, 'FFXSLN', key);
    await tester.runAsync(() => precacheImage(const AssetImage('assets/images/splash_logo.png'), key.currentContext!));
    await tester.pump();
    await tester.runAsync(() async {
      final ui.Image image = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: kInvitePixelRatio);
      expect((image.width, image.height), (1080, 1350));
      final out = Platform.environment['INVITE_PREVIEW'];
      if (out != null) await File(out).writeAsBytes((await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
  });

  test('message joint : le code et le lien', () {
    expect(inviteMessage('FFXSLN'), allOf(contains('FFXSLN'), contains('https://www.wineshare.fr')));
    expect(inviteMessage(''), allOf(isNot(contains('code')), contains('https://www.wineshare.fr')));
    expect(inviteMessage('', custom: 'Viens !'), 'Viens ! https://www.wineshare.fr');
  });
}
