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

KybDossier _dossier(KybStatus status, {String? reason, bool license = true, String? claim, KybClaimResult? claimResult}) => KybDossier(
      lastName: 'Ancien',
      firstName: 'Nom',
      companyName: 'Ancienne SAS',
      identityDocPath: 'kyb/u1/identity',
      kbisDocPath: 'kyb/u1/kbis',
      license4DocPath: license ? 'kyb/u1/license4' : null,
      status: status,
      rejectionReason: reason,
      claimEstablishmentId: claim,
      claimResult: claimResult,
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

  /// Étape « code postal de l'établissement » (zone ouverte) : saisit [cp] et continue vers le formulaire.
  Future<void> passGate(WidgetTester tester, {String cp = '75003'}) async {
    await tester.enterText(find.byType(EditableText).first, cp);
    await tester.tap(find.text('Continuer'));
    await tester.pumpAndSettle();
  }

  Future<void> pump(
    WidgetTester tester, {
    required Stream<KybDossier?> Function() dossier,
    UserModel? user,
    bool settle = true,
    // Un pro sans dossier voit d'abord le choix « récupérer / créer » : sauf test dédié, on passe par « Créer » pour atteindre le formulaire.
    bool skipChoice = true,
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
    if (settle && skipChoice && find.text('Récupérer mon établissement').evaluate().isNotEmpty) {
      await tester.tap(find.text('Créer mon établissement'));
      await tester.pumpAndSettle();
      await passGate(tester);
    }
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

  group('zone ouverte (Île-de-France)', () {
    Future<void> toGate(WidgetTester tester) async {
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Créer mon établissement'));
      await tester.pumpAndSettle();
    }

    testWidgets('code postal incomplet : message, on reste sur l’étape', (tester) async {
      await toGate(tester);
      await tester.enterText(find.byType(EditableText).first, '750');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(find.text('Saisissez un code postal à 5 chiffres.'), findsOneWidget);
      expect(send(), findsNothing);
    });

    testWidgets('Bretagne : « pas encore disponible », pas de formulaire KYB, rien dans kyb', (tester) async {
      await toGate(tester);
      await passGate(tester, cp: '35000');

      expect(find.text('Pas encore disponible dans votre région'), findsOneWidget);
      expect(find.textContaining('Île-de-France'), findsOneWidget);
      expect(send(), findsNothing);
      expect((await db.collection('kyb').doc('u1').get()).exists, isFalse);
    });

    testWidgets('pré-inscription : nom et e-mail obligatoires, puis écrite dans proWaitlist', (tester) async {
      await toGate(tester);
      await passGate(tester, cp: '35000');

      await tester.tap(find.text('Me pré-inscrire'));
      await tester.pumpAndSettle();
      expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
      expect(find.text('Saisissez une adresse e-mail valide.'), findsOneWidget);
      expect((await db.collection('proWaitlist').doc('u1').get()).exists, isFalse);

      await tester.enterText(find.byType(EditableText).at(0), '  Le Phare ');
      await tester.enterText(find.byType(EditableText).at(1), 'Rennes');
      await tester.enterText(find.byType(EditableText).at(2), 'pro@example.com');
      await tester.tap(find.text('Me pré-inscrire'));
      await tester.pumpAndSettle();

      final saved = (await db.collection('proWaitlist').doc('u1').get()).data()!;
      expect(saved['establishmentName'], 'Le Phare');
      expect(saved['postalCode'], '35000');
      expect(saved['city'], 'Rennes');
      expect(saved['email'], 'pro@example.com');
      expect(find.text('Pré-inscription enregistrée'), findsOneWidget);
      expect((await db.collection('kyb').doc('u1').get()).exists, isFalse);
    });

    testWidgets('« Modifier le code postal » ramène à l’étape, une zone ouverte ouvre le formulaire', (tester) async {
      await toGate(tester);
      await passGate(tester, cp: '35000');
      await tester.tap(find.text('Modifier le code postal'));
      await tester.pumpAndSettle();
      await passGate(tester, cp: '92100');

      expect(send(), findsOneWidget);
    });

    testWidgets('fiche à récupérer hors zone : même blocage', (tester) async {
      await db.collection('establishments').doc('e9').set({'name': 'Chez Armor', 'city': 'Brest', 'postalCode': '29200'});
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Récupérer mon établissement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'armor');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chez Armor'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      expect(find.text('Pas encore disponible dans votre région'), findsOneWidget);
      expect(send(), findsNothing);
    });
  });

  group('récupérer mon établissement', () {
    Future<void> seedFiches() async {
      await db.collection('establishments').doc('e1').set({'name': 'Le Barav', 'city': 'Paris', 'address': '12 rue de Rivoli', 'postalCode': '75001'});
      await db.collection('establishments').doc('e2').set({'name': 'Barav Annexe', 'city': 'Lyon', 'ownerUid': 'autre'});
      await db.collection('establishments').doc('e3').set({'name': 'Cave Durand', 'city': 'Nantes'});
    }

    testWidgets('sans dossier : le choix d’abord, ni formulaire ni recherche', (tester) async {
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);

      expect(find.text('Votre établissement'), findsOneWidget);
      expect(find.text('Récupérer mon établissement'), findsOneWidget);
      expect(find.text('Créer mon établissement'), findsOneWidget);
      expect(send(), findsNothing);
      expect(find.text('Se déconnecter'), findsOneWidget);
    });

    testWidgets('« Créer mon établissement » : le formulaire habituel, sans fiche demandée', (tester) async {
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Créer mon établissement'));
      await tester.pumpAndSettle();
      expect(find.text('Où se trouve votre établissement ?'), findsOneWidget);
      expect(send(), findsNothing, reason: 'le formulaire attend le code postal');
      await passGate(tester);

      expect(send(), findsOneWidget);
      expect(find.text('Établissement à récupérer'), findsNothing);
    });

    testWidgets('recherche : deux caractères minimum, uniquement les fiches sans propriétaire', (tester) async {
      await seedFiches();
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Récupérer mon établissement'));
      await tester.pumpAndSettle();
      expect(find.text('Saisissez au moins deux caractères pour lancer la recherche.'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'b');
      await tester.pumpAndSettle();
      expect(find.text('Le Barav'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'barav');
      await tester.pumpAndSettle();
      expect(find.text('Le Barav'), findsOneWidget);
      expect(find.text('12 rue de Rivoli, 75001 Paris'), findsOneWidget);
      expect(find.text('Barav Annexe'), findsNothing, reason: 'fiche déjà gérée par un autre compte');
      expect(find.text('Cave Durand'), findsNothing);
    });

    testWidgets('recherche sans résultat : message et « Créer mon établissement » mène au formulaire', (tester) async {
      await seedFiches();
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Récupérer mon établissement'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(EditableText), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Aucun établissement trouvé'), findsOneWidget);

      await tester.tap(find.text('Créer mon établissement'));
      await tester.pumpAndSettle();
      await passGate(tester);
      expect(send(), findsOneWidget);
    });

    testWidgets('fiche choisie : rappelée au formulaire, « Changer » ramène à la recherche, l’envoi écrit la demande', (tester) async {
      await seedFiches();
      await pump(tester, dossier: () => Stream.value(null), skipChoice: false);
      await tester.tap(find.text('Récupérer mon établissement'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), 'barav');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Le Barav'));
      await tester.pumpAndSettle();
      expect(find.text('75001'), findsOneWidget, reason: 'code postal de la fiche prérempli');
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();
      expect(find.text('Établissement à récupérer'), findsOneWidget);
      expect(find.text('Le Barav'), findsOneWidget);
      expect(send(), findsOneWidget);

      await tester.tap(find.text('Changer'));
      await tester.pumpAndSettle();
      expect(find.text('Retrouvez votre établissement'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), 'barav');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Le Barav'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continuer'));
      await tester.pumpAndSettle();

      await fillAndPickRequired(tester);
      await tester.tap(send());
      await tester.pumpAndSettle();

      final saved = (await db.collection('kyb').doc('u1').get()).data()!;
      expect(saved['claimEstablishmentId'], 'e1');
      expect(saved['kybStatus'], 'PENDING');
      expect((await db.collection('establishments').doc('e1').get()).data()!.containsKey('ownerUid'), isFalse, reason: 'rien n’est rattaché à la demande');
    });

    testWidgets('en attente : le nom de la fiche demandée est rappelé', (tester) async {
      await seedFiches();
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.pending, claim: 'e1')));

      expect(find.text('Dossier en cours d\'examen'), findsOneWidget);
      expect(find.textContaining('Établissement demandé : Le Barav.'), findsOneWidget);
    });

    testWidgets('validé avec une fiche demandée : attend le rattachement, puis rend la main une fois fait', (tester) async {
      final stream = StreamController<KybDossier?>.broadcast();
      addTearDown(stream.close);
      await pump(tester, dossier: () => stream.stream, settle: false);

      stream.add(_dossier(KybStatus.approved, claim: 'e1'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Rattachement de votre établissement en cours…'), findsOneWidget);
      expect(find.text('app ouverte'), findsNothing);

      stream.add(_dossier(KybStatus.approved, claim: 'e1', claimResult: KybClaimResult.attached));
      await tester.pumpAndSettle();
      expect(find.text('app ouverte'), findsOneWidget);
    });

    testWidgets('validé mais fiche déjà prise : message, puis « Créer mon établissement » rend la main', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.approved, claim: 'e1', claimResult: KybClaimResult.alreadyOwned)), skipChoice: false);

      expect(find.text('Établissement non rattaché'), findsOneWidget);
      expect(find.textContaining('déjà géré par un autre compte'), findsOneWidget);
      expect(find.text('app ouverte'), findsNothing);

      await tester.tap(find.text('Créer mon établissement'));
      await tester.pumpAndSettle();
      expect(find.text('app ouverte'), findsOneWidget);
    });

    testWidgets('validé mais fiche disparue : message dédié', (tester) async {
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.approved, claim: 'e1', claimResult: KybClaimResult.notFound)), skipChoice: false);

      expect(find.text('Établissement non rattaché'), findsOneWidget);
      expect(find.textContaining('n\'existe plus'), findsOneWidget);
    });

    testWidgets('refusé : la fiche demandée est rappelée à la nouvelle soumission et reste au dossier', (tester) async {
      await seedFiches();
      await db.collection('kyb').doc('u1').set({'kybStatus': 'REJECTED', 'claimEstablishmentId': 'e1', 'rejectionReason': 'KBIS illisible'});
      await pump(tester, dossier: () => Stream.value(_dossier(KybStatus.rejected, reason: 'KBIS illisible', claim: 'e1')));
      await tester.tap(find.text('Soumettre à nouveau'));
      await tester.pumpAndSettle();

      expect(find.text('Établissement à récupérer'), findsOneWidget);
      expect(find.text('Le Barav'), findsOneWidget);
      expect(find.text('Changer'), findsNothing);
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
