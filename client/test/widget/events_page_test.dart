import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/provider/establishment_provider.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/view/page/events/events_page.dart';

UserProvider _guestUserProvider() => UserProvider(fromJson: (json, type) => json);

/// Deux événements À VENIR : « Tous » écarte les événements terminés.
Future<void> _seed(FakeFirebaseFirestore db) async {
  await db.collection(FsCollections.events).doc('soiree').set({
    'title': 'Soirée dégustation Bordeaux', 'category': 'soiree',
    'establishmentId': 'le-barav', 'establishmentName': 'Le Barav', 'city': 'Paris 3e',
    'startAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30))), 'endAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 30, hours: 3))),
    'capacity': 30, 'registeredCount': 22, 'partner': true, 'vipCost': 50, 'free': false,
  });
  await db.collection(FsCollections.events).doc('atelier').set({
    'title': 'Atelier accords mets & vins', 'category': 'atelier',
    'establishmentId': 'la-cave-d-or', 'establishmentName': "La Cave d'Or", 'city': 'Lyon',
    'startAt': Timestamp.fromDate(DateTime.now().add(const Duration(days: 36))),
    'capacity': 30, 'registeredCount': 27, 'partner': false, 'vipCost': 0, 'free': true,
  });
}

Widget _host(FakeFirebaseFirestore db) => ProviderScope(
      overrides: [
        userProvider.overrideWith((ref) => _guestUserProvider()),
        eventRepositoryProvider.overrideWithValue(EventRepository(db)),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
        lastKnownPositionProvider.overrideWithValue(() async => null),
      ],
      child: const MaterialApp(home: Scaffold(body: EventsPage())),
    );

Future<void> _pump(WidgetTester tester, FakeFirebaseFirestore db) async {
  tester.view.physicalSize = const Size(400, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(_host(db));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

void main() {
  testWidgets('onglet Tous : chips, bande de dates et une carte par événement', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db);

    // En test, .tr() renvoie la clé : les chips sont très larges et la ListView horizontale
    // n'en construit que les premiers. On vérifie leur présence, pas leur nombre.
    expect(find.byType(WsChip), findsWidgets);
    expect(find.byType(WsEventCard), findsNWidgets(2));
    expect(find.text('Soirée dégustation Bordeaux'), findsOneWidget);
    expect(find.text('Atelier accords mets & vins'), findsOneWidget);
  });

  testWidgets('recherche : le texte filtre sur titre et lieu, sinon état vide', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db);

    await tester.enterText(find.byType(TextField), 'lyon');
    await tester.pump();
    expect(find.byType(WsEventCard), findsOneWidget);
    expect(find.text('Atelier accords mets & vins'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.byType(WsEventCard), findsNothing);
    expect(find.text('app.events.empty-title'), findsOneWidget);
  });

  testWidgets('invité : l\'onglet Mes réservations est vide', (tester) async {
    final db = FakeFirebaseFirestore();
    await _seed(db);
    await _pump(tester, db);

    await tester.tap(find.text('app.events.tabs.mine'));
    await tester.pump();
    expect(find.text('app.events.empty-mine-title'), findsOneWidget);
    expect(find.byType(WsEventRow), findsNothing);
  });
}
