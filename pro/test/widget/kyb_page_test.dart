import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement (même motif que `events_tab_page_test.dart`).
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/model/kyb_dossier.dart';
import 'package:wineshare_pro/provider/kyb_provider.dart';
import 'package:wineshare_pro/repository/kyb_repository.dart';
import 'package:wineshare_pro/view/page/kyb/kyb_page.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Routeur minimal (sans les gardes de l'app) : la page `kyb` au-dessus, l'app (`/`) en dessous.
class _TestRouter extends RootStackRouter {
  @override
  late final Map<String, PageFactory> pagesMap = {
    'Kyb': (data) => MaterialPageX<dynamic>(routeData: data, child: const KybPage()),
    'Home': (data) => MaterialPageX<dynamic>(routeData: data, child: const Scaffold(body: Text('app ouverte'))),
  };

  @override
  List<RouteConfig> get routes => [
        RouteConfig('Home', path: '/'),
        RouteConfig('Kyb', path: 'kyb'),
      ];
}

/// Doublure de `MediaStorage` : retient les `put` ; [failWith] les fait échouer, [gate] les suspend.
class _Storage extends MediaStorage {
  final puts = <({String path, String contentType})>[];
  Object? failWith;
  Completer<void>? gate;

  @override
  Future<void> put({required String path, required File file, required String contentType}) async {
    await gate?.future;
    if (failWith != null) throw failWith!;
    puts.add((path: path, contentType: contentType));
  }
}

class _Users extends UserProvider {
  final UserModel? _user;
  _Users(this._user) : super(fromJson: (_, _) => null);
  @override
  UserModel? get user => _user;
}

const _pickerChannel = MethodChannel('miguelruivo.flutter.plugins.filepicker');

KybDossier _dossier(KybStatus status, {String? reason, bool license = true}) => KybDossier(
      lastName: 'Ancien',
      firstName: 'Nom',
      companyName: 'Ancienne SAS',
      identityDocPath: 'kyb/u1/identity',
      kbisDocPath: 'kyb/u1/kbis',
      license4DocPath: license ? 'kyb/u1/license4' : null,
      status: status,
      rejectionReason: reason,
    );

void main() {
  late FakeFirebaseFirestore db;
  late _Storage storage;
  late List<Map<String, Object?>> pickQueue;

  setUpAll(_loadFr);

  setUp(() {
    db = FakeFirebaseFirestore();
    storage = _Storage();
    pickQueue = [];
  });

  /// Prochain fichier renvoyé par le sélecteur de fichiers système (canal de `file_picker`).
  void queuePick(String name, {int size = 1000}) => pickQueue.add({'name': name, 'path': '/tmp/$name', 'size': size});

  Future<void> pump(
    WidgetTester tester, {
    required Stream<KybDossier?> Function() dossier,
    UserModel? user,
    bool settle = true,
  }) async {
    tester.view.physicalSize = const Size(1000, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pickerChannel, (call) async => pickQueue.isEmpty ? null : [pickQueue.removeAt(0)]);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_pickerChannel, null));
    final router = _TestRouter();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        kybDossierProvider.overrideWith((_) => dossier()),
        kybUidProvider.overrideWith((_) => Stream.value('u1')),
        kybRepositoryProvider.overrideWithValue(KybRepository(db, storage)),
        userProvider.overrideWith((_) => _Users(user)),
      ],
      child: MaterialApp.router(
        routerDelegate: router.delegate(initialRoutes: [const PageRouteInfo('Kyb', path: 'kyb')]),
        routeInformationParser: router.defaultRouteParser(),
        builder: EasyLoading.init(),
      ),
    ));
    // L'indicateur de chargement tourne sans fin : pas de pumpAndSettle tant que rien n'est chargé.
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  Finder label(String text) => find.text(text, findRichText: true);
  Finder field(int i) => find.byType(EditableText).at(i);
  Finder picker(int i) => find.text('Appuyez pour choisir un fichier').at(i);
  Finder send() => find.text('Envoyer mon dossier');

  /// Laisse partir le toast d'EasyLoading (minuteur lancé à la fin de l'animation d'entrée).
  Future<void> flushToast(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  }

  Future<void> fillAndPickRequired(WidgetTester tester) async {
    await tester.enterText(field(0), '  Dupont ');
    await tester.enterText(field(1), 'Marie');
    await tester.enterText(field(2), 'Le Barav SAS');
    queuePick('cni.pdf');
    await tester.tap(picker(0));
    await tester.pumpAndSettle();
    queuePick('kbis.PNG');
    await tester.tap(picker(0)); // le premier champ n'est plus vide : le suivant devient le premier
    await tester.pumpAndSettle();
  }

  group('chargement et erreur', () {
    testWidgets('chargement : indicateur, ni formulaire ni écran d’attente', (tester) async {
      await pump(tester, dossier: () => StreamController<KybDossier?>().stream, settle: false);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(send(), findsNothing);
      expect(find.text('Se déconnecter'), findsOneWidget);
    });

    testWidgets('erreur : message et « Réessayer » relit le dossier', (tester) async {
      var reads = 0;
      await pump(tester, dossier: () {
        reads++;
        return Stream<KybDossier?>.error(StateError('hors ligne'));
      });
      expect(find.text('Dossier indisponible'), findsOneWidget);
      expect(find.text('Vérifiez votre connexion puis réessayez.'), findsOneWidget);
      expect(reads, 1);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(reads, 2);
      expect(find.text('Se déconnecter'), findsOneWidget);
    });
  });

  group('aucun dossier : formulaire', () {
    testWidgets('titre, intro, champs à astérisque, licence facultative, indication de format, bouton', (tester) async {
      await pump(tester, dossier: () => Stream.value(null));

      expect(find.text('Vérification de votre établissement'), findsOneWidget);
      for (final l in ['Nom*', 'Prénom*', 'Raison sociale*', "Pièce d'identité*", 'Extrait KBIS*', 'Licence IV (facultative)']) {
        expect(label(l), findsOneWidget, reason: l);
      }
      expect(find.byType(EditableText), findsNWidgets(3));
      expect(find.text('Appuyez pour choisir un fichier'), findsNWidgets(3));
      expect(find.text('PDF, JPG ou PNG, 15 Mo maximum'), findsOneWidget);
      expect(send(), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
    });

    testWidgets('prénom et nom préremplis depuis le compte, raison sociale vide', (tester) async {
      await pump(tester, dossier: () => Stream.value(null), user: const UserModel(firstname: 'Marie', lastname: 'Dupont'));

      expect(tester.widget<EditableText>(field(0)).controller.text, 'Dupont');
      expect(tester.widget<EditableText>(field(1)).controller.text, 'Marie');
      expect(tester.widget<EditableText>(field(2)).controller.text, '');
    });

    testWidgets('compte sans prénom ni nom : champs vides', (tester) async {
      await pump(tester, dossier: () => Stream.value(null), user: const UserModel());

      expect(tester.widget<EditableText>(field(0)).controller.text, '');
      expect(tester.widget<EditableText>(field(1)).controller.text, '');
    });

    testWidgets('envoi avec les requis manquants : une erreur sous chaque champ, rien n’est envoyé', (tester) async {
      await pump(tester, dossier: () => Stream.value(null));
      expect(find.text('Ce champ est obligatoire.'), findsNothing); // pas d'erreur avant une tentative d'envoi

      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(find.text('Ce champ est obligatoire.'), findsNWidgets(3));
      expect(find.text('Ce document est obligatoire.'), findsNWidgets(2));
      expect(storage.puts, isEmpty);
      expect((await db.collection('kyb').doc('u1').get()).exists, isFalse);
    });

    testWidgets('fichier refusé (type) : message sous le champ, rien n’est envoyé', (tester) async {
      await pump(tester, dossier: () => Stream.value(null));
      await fillAndPickRequired(tester);
      queuePick('licence.docx');
      await tester.tap(picker(0));
      await tester.pumpAndSettle();

      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(find.text('Format refusé : PDF, JPG ou PNG uniquement.'), findsOneWidget);
      expect(storage.puts, isEmpty);
    });

    testWidgets('fichier trop gros : message sous le champ, rien n’est envoyé', (tester) async {
      await pump(tester, dossier: () => Stream.value(null));
      await tester.enterText(field(0), 'Dupont');
      await tester.enterText(field(1), 'Marie');
      await tester.enterText(field(2), 'Le Barav');
      queuePick('cni.pdf', size: kKybMaxBytes + 1);
      await tester.tap(picker(0));
      await tester.pumpAndSettle();
      queuePick('kbis.pdf');
      await tester.tap(picker(0));
      await tester.pumpAndSettle();

      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(find.text('Fichier trop volumineux (15 Mo maximum).'), findsOneWidget);
      expect(storage.puts, isEmpty);
    });

    testWidgets('formulaire complet : pièces envoyées à leurs chemins exacts, puis dossier écrit en PENDING', (tester) async {
      await pump(tester, dossier: () => Stream.value(null));
      await fillAndPickRequired(tester);

      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(storage.puts.map((p) => (p.path, p.contentType)), unorderedEquals([
        ('kyb/u1/identity', 'application/pdf'),
        ('kyb/u1/kbis', 'image/png'),
      ]));
      final data = (await db.collection('kyb').doc('u1').get()).data()!;
      expect(data['lastName'], 'Dupont');
      expect(data['firstName'], 'Marie');
      expect(data['companyName'], 'Le Barav SAS');
      expect(data['license4DocPath'], isNull);
      expect(data['kybStatus'], 'PENDING');
    });

    testWidgets('pendant l’envoi : bouton en chargement et inactif, un second toucher n’envoie rien de plus', (tester) async {
      storage.gate = Completer<void>();
      await pump(tester, dossier: () => Stream.value(null));
      await fillAndPickRequired(tester);

      await tester.tap(send());
      await tester.pump();
      var button = tester.widget<Button>(find.byType(Button));
      expect(button.enabled, isFalse);
      expect(button.isLoading, isTrue);
      await tester.tap(find.byType(Button), warnIfMissed: false);
      await tester.pump();

      storage.gate!.complete();
      await tester.pumpAndSettle();
      expect(storage.puts, hasLength(2));
      button = tester.widget<Button>(find.byType(Button));
      expect(button.enabled, isTrue);
    });

    testWidgets('échec de l’envoi : toast générique, aucune donnée dans les journaux, dossier non écrit', (tester) async {
      final logs = <String>[];
      final previous = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
      storage.failWith = StateError('permission denied kyb/u1/identity Dupont');
      await pump(tester, dossier: () => Stream.value(null));
      await fillAndPickRequired(tester);

      await tester.tap(send());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      debugPrint = previous; // restauré avant la fin du test : flutter_test vérifie les variables de débogage
      expect(find.text('Une erreur est survenue, veuillez recommencer.'), findsOneWidget);
      expect(logs, isEmpty);
      expect((await db.collection('kyb').doc('u1').get()).exists, isFalse);
      await flushToast(tester);
      expect(tester.widget<Button>(find.byType(Button)).enabled, isTrue);
    });
  });

  group('dossier en attente', () {
    testWidgets('écran d’attente : titre, message, déconnexion, ni formulaire ni bouton d’envoi', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.pending)));

      expect(find.text('Dossier en cours d\'examen'), findsOneWidget);
      expect(find.text('Votre dossier est en cours d\'examen par l\'équipe WineShare. Vous aurez accès à l\'application dès sa validation.'), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
      expect(send(), findsNothing);
      expect(find.byType(EditableText), findsNothing);
    });

    testWidgets('statut illisible : même écran d’attente, jamais le formulaire', (tester) async {
      await pump(tester, dossier: () => Stream.value(const KybDossier()));

      expect(find.text('Dossier en cours d\'examen'), findsOneWidget);
      expect(send(), findsNothing);
    });
  });

  group('dossier refusé', () {
    testWidgets('titre et motif de l’administrateur, bouton « Soumettre à nouveau », déconnexion', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'KBIS illisible')));

      expect(find.text('Dossier refusé'), findsOneWidget);
      expect(find.text('KBIS illisible'), findsOneWidget);
      expect(find.text('Soumettre à nouveau'), findsOneWidget);
      expect(find.text('Se déconnecter'), findsOneWidget);
      expect(send(), findsNothing);
    });

    testWidgets('motif vide ou blanc : texte par défaut', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: '   ')));

      expect(find.text('Votre dossier n\'a pas pu être validé. Vous pouvez le corriger et le soumettre à nouveau.'), findsOneWidget);
    });

    testWidgets('« Soumettre à nouveau » ouvre le formulaire prérempli, pièces déjà envoyées signalées', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'KBIS illisible')));

      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      expect(tester.widget<EditableText>(field(0)).controller.text, 'Ancien');
      expect(tester.widget<EditableText>(field(1)).controller.text, 'Nom');
      expect(tester.widget<EditableText>(field(2)).controller.text, 'Ancienne SAS');
      expect(find.text('Pièce déjà envoyée'), findsNWidgets(3));
      expect(find.text('Appuyez pour choisir un fichier'), findsNothing);
      expect(send(), findsOneWidget);
    });

    testWidgets('sans rien changer : update en PENDING, aucune pièce renvoyée, motif intact', (tester) async {
      await db.collection('kyb').doc('u1').set({
        'lastName': 'Ancien',
        'firstName': 'Nom',
        'companyName': 'Ancienne SAS',
        'identityDocPath': 'kyb/u1/identity',
        'kbisDocPath': 'kyb/u1/kbis',
        'license4DocPath': 'kyb/u1/license4',
        'kybStatus': 'REJECTED',
        'rejectionReason': 'KBIS illisible',
        'reviewedBy': 'admin1',
      });
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'KBIS illisible')));
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(storage.puts, isEmpty);
      final data = (await db.collection('kyb').doc('u1').get()).data()!;
      expect(data['kybStatus'], 'PENDING');
      expect(data['rejectionReason'], 'KBIS illisible');
      expect(data['reviewedBy'], 'admin1');
      expect(data['license4DocPath'], 'kyb/u1/license4');
    });

    testWidgets('pièce remplacée : seul le nouveau fichier part ; licence retirée : license4DocPath null', (tester) async {
      await db.collection('kyb').doc('u1').set({'kybStatus': 'REJECTED', 'rejectionReason': 'x', 'license4DocPath': 'kyb/u1/license4'});
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'x')));
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close_rounded).at(2)); // retire la licence IV
      await tester.pumpAndSettle();
      queuePick('nouveau-kbis.jpg');
      await tester.tap(find.text('Pièce déjà envoyée').at(1)); // remplace le KBIS
      await tester.pumpAndSettle();
      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(storage.puts.map((p) => (p.path, p.contentType)), [('kyb/u1/kbis', 'image/jpeg')]);
      final data = (await db.collection('kyb').doc('u1').get()).data()!;
      expect(data['kybStatus'], 'PENDING');
      expect(data['license4DocPath'], isNull);
      expect(data['kbisDocPath'], 'kyb/u1/kbis');
    });

    testWidgets('pièce requise retirée sans remplacement : erreur, rien n’est envoyé', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'x')));
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.close_rounded).at(0)); // retire la pièce d'identité
      await tester.pumpAndSettle();
      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(find.text('Ce document est obligatoire.'), findsOneWidget);
      expect(storage.puts, isEmpty);
    });

    testWidgets('dossier repris sans pièces (chemins null) : les pièces requises sont à fournir', (tester) async {
      await pump(tester, dossier: () => Stream.value(const KybDossier(companyName: 'Repris', status: KybStatus.rejected)));
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      expect(find.text('Pièce déjà envoyée'), findsNothing);
      await tester.tap(send());
      await tester.pumpAndSettle();

      expect(find.text('Ce document est obligatoire.'), findsNWidgets(2));
    });

    testWidgets('après l’envoi, le dossier repasse en PENDING : écran d’attente (puis un nouveau refus montre son motif)', (tester) async {
      final stream = StreamController<KybDossier?>.broadcast();
      addTearDown(stream.close);
      await db.collection('kyb').doc('u1').set({'kybStatus': 'REJECTED', 'license4DocPath': null});
      await pump(tester, dossier: () => stream.stream, settle: false);
      stream.add(_dossier(KybStatus.rejected, reason: 'premier motif', license: false));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();
      expect(send(), findsOneWidget);

      stream.add(_dossier(KybStatus.pending, reason: 'premier motif', license: false));
      await tester.pumpAndSettle();
      expect(find.text('Dossier en cours d\'examen'), findsOneWidget);
      stream.add(_dossier(KybStatus.rejected, reason: 'second motif', license: false));
      await tester.pumpAndSettle();

      expect(find.text('Dossier refusé'), findsOneWidget);
      expect(find.text('second motif'), findsOneWidget);
      expect(send(), findsNothing);
    });
  });

  group('dossier approuvé', () {
    testWidgets('retour à l’app : la page n’affiche ni formulaire ni attente', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.approved)));

      expect(find.text('app ouverte'), findsOneWidget);
      expect(find.byType(KybPage), findsNothing);
    });

    testWidgets('validation reçue pendant que la page est ouverte : retour à l’app, une seule fois', (tester) async {
      final stream = StreamController<KybDossier?>.broadcast();
      addTearDown(stream.close);
      await pump(tester, dossier: () => stream.stream, settle: false);
      stream.add(_dossier(KybStatus.pending));
      await tester.pumpAndSettle();
      expect(find.text('Dossier en cours d\'examen'), findsOneWidget);

      stream.add(_dossier(KybStatus.approved));
      await tester.pumpAndSettle();
      expect(find.text('app ouverte'), findsOneWidget);

      stream.add(_dossier(KybStatus.approved, reason: 'même dossier relu'));
      await tester.pumpAndSettle();
      expect(find.text('app ouverte'), findsOneWidget);
    });
  });
}
