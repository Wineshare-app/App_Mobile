import 'dart:async';

import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wineshare/util/map_markers.dart';
import 'package:wineshare/view/widget/event_map_card.dart';

Future<int> _pump(WidgetTester tester, {(double, double)? position, bool premium = false}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  var taps = 0;
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: EventMapCard(position: position, premium: premium, onTap: () => taps++))));
  await tester.tap(find.byType(EventMapCard));
  await tester.pump();
  return taps;
}

void main() {
  // La carte demande une vue native. Sans réponse, l'appel échoue, et sous runAsync l'erreur remonte une fois sur trois :
  // la demande reste donc en attente pendant le test.
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  setUp(() => messenger.setMockMethodCallHandler(SystemChannels.platform_views, (_) => Completer<Object?>().future));
  tearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform_views, null));

  testWidgets('avec une position : carte figée, un seul repère, pas de repli', (tester) async {
    final taps = await _pump(tester, position: (48.85, 2.35));
    final map = tester.widget<GoogleMap>(find.byType(GoogleMap));
    expect(map.markers.single.position, const LatLng(48.85, 2.35));
    expect(map.initialCameraPosition.target, const LatLng(48.85, 2.35));
    expect(map.initialCameraPosition.zoom, 15);
    expect(
      [map.scrollGesturesEnabled, map.zoomGesturesEnabled, map.rotateGesturesEnabled, map.tiltGesturesEnabled, map.zoomControlsEnabled, map.myLocationButtonEnabled, map.mapToolbarEnabled],
      everyElement(isFalse),
    );
    expect(find.text('app.feed.go'), findsNothing);
    expect(taps, 1);
  });

  testWidgets('sans position : bloc de repli, aucune carte', (tester) async {
    final taps = await _pump(tester);
    expect(find.byType(GoogleMap), findsNothing);
    expect(find.text('app.feed.go'), findsOneWidget);
    expect(find.byIcon(WsGlyphs.location), findsOneWidget);
    expect(taps, 1);
  });
  testWidgets('repère : ancre en bas au centre, repli teinté avant le chargement de l’icône', (tester) async {
    await _pump(tester, position: (48.85, 2.35));
    final m = tester.widget<GoogleMap>(find.byType(GoogleMap)).markers.single;
    expect(m.anchor, const Offset(.5, 1));
    expect(m.icon, isNot(same(BitmapDescriptor.defaultMarker)));
  });

  for (final premium in [true, false]) {
    testWidgets('repère : icône de l’Explorer (premium: $premium) une fois chargée', (tester) async {
      final expected = await tester.runAsync(() => ExplorePins.of(premium: premium, selected: false, dpr: 1.0));
      await _pump(tester, position: (48.85, 2.35), premium: premium);
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump();
      expect(tester.widget<GoogleMap>(find.byType(GoogleMap)).markers.single.icon, same(expected));
    });
  }
}
