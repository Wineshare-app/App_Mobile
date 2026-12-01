import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/view/page/establishment/wine_list_page.dart';

Future<void> _seed(FakeFirebaseFirestore db, {required int wines, bool premium = false}) async {
  await db.collection(FsCollections.establishments).doc('le-barav').set({'name': 'Le Barav', 'city': 'Paris 3e', 'premium': premium});
  for (var i = 0; i < wines; i++) {
    // rank inversé : w0 est le dernier de la carte du pro, w{n-1} le premier.
    await db.collection(FsCollections.establishments).doc('le-barav').collection('wineList').doc('w$i').set({
      'name': 'Vin $i', 'region': 'Bordeaux, France', 'wineId': 'w$i', 'rank': wines - 1 - i, 'glassPrice': 10 + i,
    });
  }
}

Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db, String id) async {
  tester.view.physicalSize = const Size(400, 3000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
      wineListReaderProvider.overrideWithValue(WineListReader(db)),
      postRepositoryProvider.overrideWithValue(PostRepository(db)),
      lastKnownPositionProvider.overrideWithValue(() async => null),
    ],
    child: MaterialApp(home: WineListPage(id: id)),
  ));
  // Pompes explicites (pas de pumpAndSettle : animation permanente d'un widget ui_kosmos), le délai laisse résoudre les lectures.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

void main() {
  testWidgets('un établissement Premium montre toute sa carte, dans l\'ordre du pro, avec les prix', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 9, premium: true);
    await _pump(tester, db, 'le-barav');

    final rows = tester.widgetList<WsWineRow>(find.byType(WsWineRow)).toList();
    expect(rows.length, 9);
    expect(rows.first.wine.name, 'Vin 8');
    expect(rows.first.price, '18 €');
    expect(rows.last.wine.name, 'Vin 0');
  });

  testWidgets('un établissement non Premium n\'en montre que 5', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 9);
    await _pump(tester, db, 'le-barav');

    expect(find.byType(WsWineRow), findsNWidgets(5));
  });

  testWidgets('carte vide : message, aucune ligne', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 0);
    await _pump(tester, db, 'le-barav');

    expect(find.byType(WsWineRow), findsNothing);
    expect(find.text('app.establishment.wines-empty'), findsOneWidget);
  });

  testWidgets('non Premium avec des vins : mention présente', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 3);
    await _pump(tester, db, 'le-barav');

    expect(find.text('app.establishment.wines-notice'), findsOneWidget);
  });

  testWidgets('Premium : mention absente', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 3, premium: true);
    await _pump(tester, db, 'le-barav');

    expect(find.text('app.establishment.wines-notice'), findsNothing);
  });

  testWidgets('non Premium sans vin : mention absente', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db, wines: 0);
    await _pump(tester, db, 'le-barav');

    expect(find.text('app.establishment.wines-notice'), findsNothing);
  });

  testWidgets('établissement inexistant : état indisponible', (tester) async {
    final db = FakeFirebaseFirestore();
    await _pump(tester, db, 'ghost');

    expect(find.text('app.establishment.unavailable-title'), findsOneWidget);
    expect(find.byType(WsWineRow), findsNothing);
  });
}
