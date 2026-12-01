import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
// Doublure du lanceur d'URL, comme dans le test du Premium de l'app pro.
// ignore: depend_on_referenced_packages
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/link.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';
import 'package:wineshare/util/post_actions.dart';
import 'package:wineshare/util/stats_recorder.dart';
import 'package:wineshare/view/page/events/event_page.dart';

class _FakeLauncher extends UrlLauncherPlatform with MockPlatformInterfaceMixin {
  final launched = <String>[];
  @override
  LinkDelegate? get linkDelegate => null;
  @override
  Future<bool> canLaunch(String url) async => true;
  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    launched.add(url);
    return true;
  }
}

class _Repo extends EventRepository {
  final left = <String>[];
  _Repo() : super(FakeFirebaseFirestore());
  @override
  Future<void> leave(String eventId) async => left.add(eventId);
}

EventModel _event(DateTime start) => EventModel(id: 'e1', title: 'Haha', capacity: 2, registeredCount: 1, startAt: start, endAt: start.add(const Duration(hours: 2)));

class _FailingEstablishments extends EstablishmentRepository {
  _FailingEstablishments() : super(FakeFirebaseFirestore());
  @override
  Future<EstablishmentModel?> fetchById(String id) async => throw Exception('permission-denied');
}

Future<_Repo> _pump(WidgetTester tester, {required EventModel event, required bool joined, EstablishmentRepository? establishments}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final repo = _Repo();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      userProvider.overrideWith((ref) => UserProvider(fromJson: (json, type) => json)),
      statsRecorderProvider.overrideWithValue(StatsRecorder((_) async {})),
      eventRepositoryProvider.overrideWithValue(repo),
      if (establishments != null) establishmentRepositoryProvider.overrideWithValue(establishments),
      eventsProvider.overrideWith((ref) => Stream.value([event])),
      myReservationsProvider.overrideWith((ref) => Stream.value(joined ? {'e1'} : <String>{})),
    ],
    child: MaterialApp(builder: EasyLoading.init(), home: const EventPage(id: 'e1')),
  ));
  await tester.pump();
  await tester.pump();
  return repo;
}

void main() {
  final future = DateTime.now().add(const Duration(days: 5));

  testWidgets('lecture de la fiche en erreur : la page s\'affiche avec le repli « S\'y rendre »', (tester) async {
    final event = _event(future).copyWith(establishmentId: 'est1');
    await _pump(tester, event: event, joined: false, establishments: _FailingEstablishments());
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('app.events.leave'), findsNothing);
    expect(find.text('Haha'), findsWidgets);
  });

  testWidgets('inscrit à un évènement à venir : « Se désinscrire » ; confirmer appelle leave', (tester) async {
    final repo = await _pump(tester, event: _event(future), joined: true);
    expect(find.text('app.events.leave'), findsOneWidget);
    expect(find.text('app.events.joined'), findsNothing);

    await tester.tap(find.text('app.events.leave'));
    await tester.pumpAndSettle();
    expect(repo.left, isEmpty); // il faut d'abord confirmer
    await tester.tap(find.text('app.events.leave-confirm.ok'));
    await tester.pumpAndSettle();
    expect(repo.left, ['e1']);
    await tester.pump(const Duration(seconds: 3)); // toast EasyLoading
  });

  testWidgets('abandonner la confirmation ne désinscrit pas', (tester) async {
    final repo = await _pump(tester, event: _event(future), joined: true);
    await tester.tap(find.text('app.events.leave'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('utils.cancel'));
    await tester.pumpAndSettle();
    expect(repo.left, isEmpty);
  });

  testWidgets('évènement commencé : « Vous participez » grisé, pas de désinscription', (tester) async {
    await _pump(tester, event: _event(DateTime.now().subtract(const Duration(hours: 1))), joined: true);
    expect(find.text('app.events.joined'), findsOneWidget);
    expect(find.text('app.events.leave'), findsNothing);
  });

  testWidgets('non inscrit : « Participer », pas de désinscription', (tester) async {
    await _pump(tester, event: _event(future), joined: false);
    expect(find.text('app.events.join'), findsOneWidget);
    expect(find.text('app.events.leave'), findsNothing);
  });

  EventModel paid(DateTime start, {bool? paidOnSite, double? price}) =>
      _event(start).copyWith(paidOnSite: paidOnSite, onSitePrice: price);

  testWidgets('payant sur place : le prix est affiché', (tester) async {
    await _pump(tester, event: paid(future, paidOnSite: true, price: 12.5), joined: false);
    expect(find.text('app.events.on-site-paid'), findsOneWidget);
    expect(find.text('app.events.on-site-free'), findsNothing);
  });

  testWidgets('gratuit sur place : mention affichée', (tester) async {
    await _pump(tester, event: paid(future, paidOnSite: false), joined: false);
    expect(find.text('app.events.on-site-free'), findsOneWidget);
    expect(find.text('app.events.on-site-paid'), findsNothing);
  });

  testWidgets('prix sur place non renseigné : aucune ligne', (tester) async {
    await _pump(tester, event: paid(future), joined: false);
    expect(find.text('app.events.on-site-free'), findsNothing);
    expect(find.text('app.events.on-site-paid'), findsNothing);
  });

  testWidgets('participer à un évènement payant sur place : confirmation avec le prix, pas « gratuit »', (tester) async {
    currentAuthUid = () => 'me';
    await _pump(tester, event: paid(future, paidOnSite: true, price: 12.5), joined: false);
    await tester.tap(find.text('app.events.join'));
    await tester.pumpAndSettle();
    expect(find.text('app.events.confirm.on-site'), findsOneWidget);
    expect(find.text('app.events.confirm.free'), findsNothing);
  });

  group('lien de réservation', () {
    const book = 'app.events.book-online';
    EventModel withLink(DateTime start, Object? url) => _event(start).copyWith(registrationUrl: url as String?);

    testWidgets('absent ou vide : aucun bouton, « Participer » inchangé', (tester) async {
      for (final url in [null, '', '   ']) {
        await _pump(tester, event: withLink(future, url), joined: false);
        expect(find.text(book), findsNothing, reason: '$url');
        expect(find.text('app.events.join'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('https valide : second bouton, « Participer » conservé, le tap ouvre le lien', (tester) async {
      final launcher = _FakeLauncher();
      UrlLauncherPlatform.instance = launcher;
      await _pump(tester, event: withLink(future, 'https://billetterie.example.com/soiree'), joined: false);
      expect(find.text(book), findsOneWidget);
      expect(find.text('app.events.join'), findsOneWidget);
      await tester.tap(find.text(book));
      await tester.pump();
      expect(launcher.launched, ['https://billetterie.example.com/soiree']);
    });

    testWidgets('inscrit : le bouton de désinscription reste, avec le second bouton', (tester) async {
      await _pump(tester, event: withLink(future, 'https://example.com/r'), joined: true);
      expect(find.text('app.events.leave'), findsOneWidget);
      expect(find.text(book), findsOneWidget);
    });

    testWidgets('évènement complet : le second bouton reste affiché', (tester) async {
      final full = withLink(future, 'https://example.com/r').copyWith(capacity: 2, registeredCount: 2);
      await _pump(tester, event: full, joined: false);
      expect(find.text('app.events.seats-full'), findsWidgets);
      expect(find.text(book), findsOneWidget);
    });

    testWidgets('http, autre schéma, mal formé, sans hôte, de type inattendu : aucun bouton, aucune erreur', (tester) async {
      for (final url in ['http://example.com', 'javascript:alert(1)', 'ftp://example.com', 'https://', 'https://exa mple.com', 'pas un lien']) {
        await _pump(tester, event: withLink(future, url), joined: false);
        expect(find.text(book), findsNothing, reason: url);
        expect(tester.takeException(), isNull, reason: url);
      }
    });

    testWidgets('évènement passé : aucun bouton', (tester) async {
      final past = DateTime.now().subtract(const Duration(days: 3));
      await _pump(tester, event: withLink(past, 'https://example.com/r'), joined: false);
      expect(find.text(book), findsNothing);
    });
  });
}
