import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
// `Localization` et `Translations` ne sont pas réexportés par `easy_localization.dart` : import
// d'implémentation assumé, dans un test seulement, pour charger les vrais libellés.
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/repository/address_suggester.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/widget/day_hours_sheet.dart';
import 'package:wineshare_pro/view/widget/est_form_shells.dart';
import 'package:wineshare_pro/view/widget/establishment_form.dart';
import 'package:wineshare_pro/view/widget/quota_banner.dart';
import 'package:wineshare_pro/view/widget/tags_sheet.dart';

import '../support/spy_router.dart';

void _loadFr() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

const _barav = EstablishmentModel(
  id: 'le-barav',
  name: 'Le Barav',
  type: kEstTypeBar,
  description: 'Bar à vin nature',
  address: '6 rue Charles-François Dupuis',
  tags: ['Tranquille', 'Vins nature'],
);

/// `MediaStorage` sans Firebase — le formulaire n'envoie rien dans ces tests, mais le provider
/// est construit dès qu'on lit le contrôleur.
class _NoStorage extends MediaStorage {}

ProviderContainer? _container;

/// [premium] vaut `true` par défaut : les tests du formulaire sont ceux d'un abonné ; le non-abonné a son groupe.
Widget _host(Widget child, {AddressSuggester? suggester, bool premium = true, SpyRouter? router}) => ProviderScope(
      overrides: [
        isPremiumProvider.overrideWithValue(premium),
        establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(FakeFirebaseFirestore())),
        mediaStorageProvider.overrideWithValue(_NoStorage()),
        // Par défaut jamais le réseau : une source qui ne répond rien.
        addressSuggesterProvider.overrideWithValue(suggester ?? AddressSuggester(transport: (_) async => '{"features": []}')),
      ],
      child: Consumer(builder: (context, ref, _) {
        _container = ProviderScope.containerOf(context);
        return withSpyRouter(
          router ?? SpyRouter(),
          MaterialApp(builder: EasyLoading.init(), home: Scaffold(body: SizedBox(width: 333, child: SingleChildScrollView(child: child)))),
        );
      }),
    );

EstablishmentFormState get _state => _container!.read(establishmentFormControllerProvider);

/// Le contenu réel des champs, dans l'ordre de p-093 : Nom, Description, Adresse, puis E-mail et Téléphone de contact.
List<String> _texts(WidgetTester tester) => tester.widgetList<TextField>(find.byType(TextField)).map((f) => f.controller?.text ?? '').toList();

/// Hôte sans override : le `Button` de la feuille exige quand même un ProviderScope, et le
/// refus au-delà du plafond passe par un toast EasyLoading, qui exige son overlay.
Widget _bare(Widget child) => ProviderScope(
      child: MaterialApp(builder: EasyLoading.init(), home: Scaffold(body: SizedBox(width: 333, child: SingleChildScrollView(child: child)))),
    );

void main() {
  setUpAll(_loadFr);
  tearDown(() => _container = null);

  group('EstSegmented', () {
    testWidgets('un tap sur le segment inactif le bascule', (tester) async {
      var picked = -1;
      await tester.pumpWidget(_bare(EstSegmented(labels: const ['Bar à vin', 'Caviste'], activeIndex: 0, onChanged: (i) => picked = i)));
      await tester.tap(find.text('Caviste'));
      expect(picked, 1);
    });

    testWidgets('sans onChanged il reste un simple rendu', (tester) async {
      await tester.pumpWidget(_bare(const EstSegmented(labels: ['Bar à vin', 'Caviste'], activeIndex: 0)));
      await tester.tap(find.text('Caviste'));
      await tester.pump();
    });
  });

  group('EstTagsSheetBody', () {
    Future<List<String>?> pumpSheet(WidgetTester tester, List<String> selected) async {
      List<String>? out;
      await tester.pumpWidget(_bare(EstTagsSheetBody(selected: selected, onDone: (v) => out = v)));
      return out;
    }

    testWidgets('le catalogue figé est affiché en entier', (tester) async {
      await pumpSheet(tester, const []);
      for (final t in kEstablishmentTags) {
        expect(find.text(t), findsOneWidget, reason: '$t manque au catalogue affiché');
      }
    });

    testWidgets('une chip sélectionnée se retire au tap', (tester) async {
      List<String>? out;
      await tester.pumpWidget(_bare(EstTagsSheetBody(selected: const ['Terrasse', 'Vins bio'], onDone: (v) => out = v)));
      await tester.tap(find.text('Terrasse'));
      await tester.pump();
      await tester.tap(find.text('Valider'));
      expect(out, ['Vins bio']);
    });

    testWidgets('au-delà du plafond l\'ajout est refusé', (tester) async {
      List<String>? out;
      final four = kEstablishmentTags.take(kMaxEstablishmentTags).toList();
      await tester.pumpWidget(_bare(EstTagsSheetBody(selected: four, onDone: (v) => out = v)));
      await tester.tap(find.text(kEstablishmentTags[kMaxEstablishmentTags]));
      await tester.pump();
      await tester.tap(find.text('Valider'));
      expect(out, four, reason: 'le 5e tag ne doit pas entrer');
    });

    testWidgets('valider est refusé sans aucun tag (champ obligatoire)', (tester) async {
      List<String>? out;
      await tester.pumpWidget(_bare(EstTagsSheetBody(selected: const [], onDone: (v) => out = v)));
      await tester.tap(find.text('Valider'));
      await tester.pump();
      expect(out, isNull);
    });
  });

  group('EstDayHoursSheetBody', () {
    Future<Map<String, dynamic>?> pumpSheet(WidgetTester tester, dynamic day) async {
      Map<String, dynamic>? out;
      await tester.pumpWidget(_bare(EstDayHoursSheetBody(day: day, onDone: (v) => out = v)));
      await tester.tap(find.text('Valider'));
      await tester.pump();
      return out;
    }

    testWidgets('12. open == close est refusé à la saisie, avec un message', (tester) async {
      // Ce n'est PAS « ouvert 24 h/24 » : ce n'est ni dessiné ni demandé.
      final out = await pumpSheet(tester, {'closed': false, 'open': 1080, 'close': 1080});
      expect(find.text('L\u2019heure de fermeture doit être différente de l\u2019heure d\u2019ouverture.'), findsOneWidget);
      expect(out, isNull, reason: 'la feuille ne rend rien tant que la plage est nulle');
    });

    testWidgets('une fermeture avant l\'ouverture (10:00 – 08:00) est refusée', (tester) async {
      final out = await pumpSheet(tester, {'closed': false, 'open': 600, 'close': 480});
      expect(find.text('L\u2019heure de fermeture doit être après l\u2019heure d\u2019ouverture, ou au plus tard à 06:00 le lendemain.'), findsOneWidget);
      expect(out, isNull);
    });

    testWidgets('18:00 – 02:00 (le lendemain, avant 06:00) reste admis', (tester) async {
      expect(await pumpSheet(tester, {'closed': false, 'open': 1080, 'close': 120}), {'closed': false, 'open': 1080, 'close': 120});
    });

    testWidgets('une plage valide ressort en minutes brutes', (tester) async {
      expect(await pumpSheet(tester, {'closed': false, 'open': 960, 'close': 1560}),
          {'closed': false, 'open': 960, 'close': 120}, reason: 'close revient à 02:00 ; la normalisation est faite à l\'écriture');
    });

    testWidgets('les deux sélecteurs affichent la plage du jour', (tester) async {
      // `FormHourField` rend sa valeur via une clé du PACKAGE : si elle manque au fichier de
      // traduction, le champ affiche la clé brute au lieu de l'heure.
      await tester.pumpWidget(_bare(EstDayHoursSheetBody(day: const {'closed': false, 'open': 960, 'close': 1560}, onDone: (_) {})));
      expect(find.text('16:00'), findsOneWidget, reason: 'ouverture');
      expect(find.text('02:00'), findsOneWidget, reason: 'fermeture, ramenée dans la journée');
    });

    testWidgets('un jour fermé ne montre aucun sélecteur et ressort fermé', (tester) async {
      Map<String, dynamic>? out;
      await tester.pumpWidget(_bare(EstDayHoursSheetBody(day: const {'closed': true}, onDone: (v) => out = v)));
      expect(find.byType(FormHourField), findsNothing);
      await tester.tap(find.text('Valider'));
      await tester.pump();
      expect(out, {'closed': true});
    });

    testWidgets('un jour absent s\'ouvre fermé, et sans heures il n\'est pas validable', (tester) async {
      Map<String, dynamic>? out;
      await tester.pumpWidget(_bare(EstDayHoursSheetBody(day: null, onDone: (v) => out = v)));
      // Décoché : les deux sélecteurs apparaissent, mais vides.
      await tester.tap(find.byType(KosmosSwicth));
      await tester.pump();
      expect(find.byType(FormHourField), findsNWidgets(2));
      await tester.tap(find.text('Valider'));
      await tester.pump();
      expect(out, isNull);
    });
  });

  group('EstablishmentForm', () {
    testWidgets('la fiche chargée remplit les champs et le formulaire est propre', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav)));
      await tester.pump();

      // Par les contrôleurs : le placeholder de p-093 est littéralement « Le Barav », donc
      // `find.text` ne distingue pas la valeur du champ de son indication.
      expect(_texts(tester), ['Le Barav', 'Bar à vin nature', '6 rue Charles-François Dupuis', '', '']);
      expect(find.text('Tranquille'), findsOneWidget);
      expect(find.text('Vins nature'), findsOneWidget);
      // La chip « + » ouvre la feuille ; le catalogue ne vit que dedans.
      expect(find.text('+'), findsOneWidget);
      expect(find.text('Cave voûtée'), findsNothing);
      expect(_state.dirty, isFalse);
    });

    testWidgets('une frappe dans « Nom » rend le formulaire sale', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav)));
      await tester.pump();

      await tester.enterText(find.byType(TextFormField).first, 'Le Barav Marais');
      await tester.pump();

      expect(_state.dirty, isTrue);
      expect(_state.name, 'Le Barav Marais');
    });

    testWidgets('le segmenté écrit le type attendu par le client', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav)));
      await tester.pump();

      await tester.tap(find.text('Caviste'));
      await tester.pump();

      expect(_state.type, kEstTypeCaviste);
      expect(_state.dirty, isTrue);
    });

    testWidgets('la description est multiligne, le nom ne l\'est pas', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav)));
      await tester.pump();

      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].maxLines, 1, reason: 'Nom');
      expect(fields[1].maxLines, greaterThan(1), reason: 'Description');
      expect(fields[2].maxLines, 1, reason: 'Adresse');
    });

    testWidgets('sans fiche, le formulaire s\'ouvre vide et propre', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm()));
      await tester.pump();

      expect(find.text('Présentez votre établissement…'), findsOneWidget);
      expect(_state.dirty, isFalse);
      expect(_state.isValid(premium: true), isFalse);
    });
  });

  group('tags selon l\'abonnement', () {
    /// Le libellé « Tags » de p-093 et son astérisque : `required` suit la règle de validité.
    bool tagsRequired(WidgetTester tester) => tester.widget<WsFieldLabel>(find.byWidgetPredicate((w) => w is WsFieldLabel && w.text == 'Tags')).required;

    testWidgets('abonné : les chips et le « + » sont là, pas de ligne verrouillée, le champ est obligatoire', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav)));
      await tester.pump();

      expect(find.text('Tranquille'), findsOneWidget);
      expect(find.text('+'), findsOneWidget);
      expect(find.byType(QuotaBanner), findsNothing);
      expect(tagsRequired(tester), isTrue);
    });

    testWidgets('non-abonné : ni chips ni « + », une ligne verrouillée à la place, le champ n\'est plus obligatoire', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav), premium: false));
      await tester.pump();

      expect(find.text('Tranquille'), findsNothing);
      expect(find.text('Vins nature'), findsNothing);
      expect(find.text('+'), findsNothing);
      expect(find.byType(QuotaBanner), findsOneWidget);
      expect(find.textContaining('Passez à l’offre Premium', findRichText: true), findsOneWidget);
      expect(tagsRequired(tester), isFalse);
    });

    testWidgets('non-abonné : la ligne verrouillée ouvre la page d\'abonnement', (tester) async {
      final spy = SpyRouter();
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav), premium: false, router: spy));
      await tester.pump();

      await tester.ensureVisible(find.byType(QuotaBanner));
      await tester.tap(find.byType(QuotaBanner));
      expect(spy.pushed, [isA<PremiumRoute>()]);
    });

    testWidgets('non-abonné : les tags déjà enregistrés ne sont ni effacés ni modifiés, le formulaire reste propre', (tester) async {
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav), premium: false));
      await tester.pump();

      expect(_state.tags, ['Tranquille', 'Vins nature']);
      expect(_state.dirty, isFalse);
    });
  });

  group('galerie selon l\'abonnement', () {
    /// Un vrai PNG sur le disque : `Image.file` d'un fichier absent lèverait pendant le test.
    File png() {
      final f = File('${Directory.systemTemp.createTempSync('galerie').path}/a.png');
      f.writeAsBytesSync(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='));
      return f;
    }

    const premiumMessage = 'Malheureusement, la galerie de votre fiche est limitée à 1 photo. Pour en ajouter plus, vous devez passer à l’abonnement Premium.';

    /// Les ouvertures du sélecteur d'images : le canal répond « rien choisi ».
    late List<String> pickerCalls;
    setUp(() {
      pickerCalls = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/image_picker'),
        (call) async {
          pickerCalls.add(call.method);
          return null;
        },
      );
    });
    tearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/image_picker'), null));

    /// Le « + » de la galerie est le premier : le second est celui du logo.
    Finder addPhoto() => find.byType(EstDashedAddBox).first;

    Future<void> open(WidgetTester tester, {required bool premium, bool withPhoto = false}) async {
      tester.view.physicalSize = const Size(400, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_host(const EstablishmentForm(establishment: _barav), premium: premium));
      await tester.pump();
      if (withPhoto) {
        _container!.read(establishmentFormControllerProvider.notifier).addPhoto(png());
        await tester.pump();
      }
    }

    testWidgets('non-abonné, déjà une photo : le « + » ouvre « Abonnement requis » au lieu du sélecteur d\'images', (tester) async {
      await open(tester, premium: false, withPhoto: true);

      await tester.tap(addPhoto());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Abonnement requis'), findsOneWidget);
      expect(find.text(premiumMessage, findRichText: true), findsOneWidget);
      expect(pickerCalls, isEmpty, reason: 'le sélecteur d\'images n\'a pas été ouvert');
      expect(_state.newPhotos, hasLength(1));
    });

    testWidgets('non-abonné, aucune photo : le « + » ouvre le sélecteur d\'images, pas la modale', (tester) async {
      await open(tester, premium: false);

      await tester.tap(addPhoto());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Abonnement requis'), findsNothing);
      expect(pickerCalls, hasLength(1));
    });

    testWidgets('abonné, déjà une photo : le « + » ouvre le sélecteur d\'images, sans limite', (tester) async {
      await open(tester, premium: true, withPhoto: true);

      await tester.tap(addPhoto());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Abonnement requis'), findsNothing);
      expect(pickerCalls, hasLength(1));
    });

    testWidgets('non-abonné : la photo posée reste retirable', (tester) async {
      await open(tester, premium: false, withPhoto: true);

      await tester.tap(find.byIcon(WsGlyphs.close));
      await tester.pump();

      expect(_state.newPhotos, isEmpty);
    });
  });

  group('suggestions d\'adresse', () {
    const bellecour = '1 Place Bellecour 69002 Lyon';
    const dupuis = '6 Rue Charles-François Dupuis 75003 Paris';

    String body(List<String> labels) => jsonEncode({
          'features': [
            for (final l in labels)
              {
                'geometry': {'coordinates': [4.832, 45.7578]},
                'properties': {'label': l, 'postcode': '69002', 'city': 'Lyon', 'context': '69, Rhône, Auvergne-Rhône-Alpes'},
              },
          ],
        });

    /// Le champ d'adresse est le troisième : Nom, Description, Adresse.
    Finder addressField() => find.byType(TextFormField).at(2);
    Finder suggestion(int i) => find.byKey(Key('address-suggestion-$i'));

    /// Ouvre le formulaire sur une source qui note ses requêtes et répond [labels].
    Future<List<String>> open(WidgetTester tester, {List<String> labels = const [bellecour, dupuis]}) async {
      final queries = <String>[];
      await tester.pumpWidget(_host(
        const EstablishmentForm(establishment: _barav),
        suggester: AddressSuggester(transport: (url) async {
          queries.add(url.queryParameters['q']!);
          return body(labels);
        }),
      ));
      await tester.pump();
      return queries;
    }

    /// Tape [text], laisse passer l'anti-rebond, la réponse et le défilement qui amène le champ en haut (Flutter ignore les
    /// touchers tant qu'un défilement animé est en cours).
    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(addressField(), text);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
    }

    testWidgets('à partir de 3 caractères, et après 300 ms, les suggestions apparaissent sous le champ', (tester) async {
      final queries = await open(tester);

      await tester.enterText(addressField(), '1 pl');
      await tester.pump(const Duration(milliseconds: 299));
      expect(queries, isEmpty, reason: 'anti-rebond : rien avant 300 ms');
      expect(suggestion(0), findsNothing);

      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump();

      expect(queries, ['1 pl']);
      expect(suggestion(0), findsOneWidget);
      expect(suggestion(1), findsOneWidget);
      expect(find.text(bellecour), findsOneWidget);
      expect(find.text(dupuis), findsOneWidget);
    });

    testWidgets('sous 3 caractères : aucune requête, et la liste déjà affichée se vide aussitôt', (tester) async {
      final queries = await open(tester);
      await type(tester, '1 place');
      expect(suggestion(0), findsOneWidget);

      await tester.enterText(addressField(), '1 ');
      await tester.pump();

      expect(suggestion(0), findsNothing);
      await tester.pump(const Duration(milliseconds: 400));
      expect(queries, ['1 place'], reason: 'aucune requête pour 2 caractères');
    });

    testWidgets('une frappe pendant l\'attente remplace la requête en attente : une seule requête, la dernière', (tester) async {
      final queries = await open(tester);

      await tester.enterText(addressField(), 'abc');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(addressField(), 'abcd');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      expect(queries, ['abcd']);
    });

    testWidgets('choisir une suggestion remplit le champ, ferme la liste et mémorise le choix', (tester) async {
      await open(tester);
      await type(tester, '1 place');

      await tester.tap(suggestion(0));
      await tester.pump();

      expect(_texts(tester)[2], bellecour);
      expect(suggestion(0), findsNothing);
      expect(_state.address, bellecour);
      expect(_state.picked?.label, bellecour);
      expect(_state.picked?.located.postalCode, '69002');
      expect(_state.dirty, isTrue);
    });

    testWidgets('modifier le texte après le choix ne rouvre pas la liste sous 3 caractères et garde l\'adresse saisie', (tester) async {
      await open(tester);
      await type(tester, '1 place');
      await tester.tap(suggestion(0));
      await tester.pump();

      await type(tester, '1 Place Bellecour 69002 Lyon, cour');

      expect(_state.address, '1 Place Bellecour 69002 Lyon, cour');
      expect(_texts(tester)[2], '1 Place Bellecour 69002 Lyon, cour');
    });

    testWidgets('une réponse en retard est ignorée : seule celle de la dernière frappe s\'affiche', (tester) async {
      final answers = <String, Completer<String>>{};
      await tester.pumpWidget(_host(
        const EstablishmentForm(establishment: _barav),
        suggester: AddressSuggester(transport: (url) => (answers[url.queryParameters['q']!] = Completer<String>()).future),
      ));
      await tester.pump();

      await tester.enterText(addressField(), 'abc');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(addressField(), 'abcd');
      await tester.pump(const Duration(milliseconds: 300));
      expect(answers.keys, ['abc', 'abcd'], reason: 'les deux requêtes sont parties, aucune n\'a répondu');

      answers['abcd']!.complete(body(['Rue de la dernière frappe 69002 Lyon']));
      await tester.pump();
      answers['abc']!.complete(body(['Rue périmée 75003 Paris']));
      await tester.pump();

      expect(find.text('Rue de la dernière frappe 69002 Lyon'), findsOneWidget);
      expect(find.text('Rue périmée 75003 Paris'), findsNothing);
    });

    testWidgets('une panne de la source : pas de liste, pas d\'erreur affichée, le champ reste libre', (tester) async {
      await tester.pumpWidget(_host(
        const EstablishmentForm(establishment: _barav),
        suggester: AddressSuggester(transport: (_) async => throw const SocketException('hors ligne')),
      ));
      await tester.pump();

      await type(tester, '1 place bellecour');

      expect(suggestion(0), findsNothing);
      expect(_state.address, '1 place bellecour');
      expect(tester.takeException(), isNull);
    });

    testWidgets('quitter le champ ferme la liste', (tester) async {
      await open(tester);
      await type(tester, '1 place');
      expect(suggestion(0), findsOneWidget);
      final focus = tester.widget<TextField>(find.byType(TextField).at(2)).focusNode!;
      expect(focus.hasFocus, isTrue, reason: 'la frappe donne le focus au champ d\'adresse');

      focus.unfocus();
      await tester.pump(); // le gestionnaire de focus applique le changement et prévient l'écouteur...
      await tester.pump(); // ... dont le `setState` se construit à l'image suivante (sur l'appareil, les images se suivent)

      expect(suggestion(0), findsNothing);
    });

    testWidgets('sur un écran bas (clavier ouvert), le champ monte en haut de la zone visible pour laisser voir plusieurs suggestions', (tester) async {
      tester.view.physicalSize = const Size(333, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, labels: const ['Adresse A 69002 Lyon', 'Adresse B 69002 Lyon', 'Adresse C 69002 Lyon', 'Adresse D 69002 Lyon', 'Adresse E 69002 Lyon']);

      await tester.enterText(addressField(), '1 place');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      expect(tester.getRect(addressField()).top, lessThan(10), reason: 'le champ est calé en haut de la zone visible');
      for (final i in [0, 1, 2]) {
        expect(tester.getRect(suggestion(i)).bottom, lessThanOrEqualTo(480), reason: 'suggestion $i visible en entier');
      }
    });

    testWidgets('sans résultat, aucune liste', (tester) async {
      await open(tester, labels: const []);

      await type(tester, 'zzzzzz');

      expect(suggestion(0), findsNothing);
    });
  });
}
