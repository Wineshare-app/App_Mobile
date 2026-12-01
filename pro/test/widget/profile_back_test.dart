import 'dart:convert';
import 'dart:io';

// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/main.dart' show initModel;
import 'package:permissionrequest/guard/permission_guard.dart';
import 'package:skeleton/guard/phone_is_set_guard.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/auth_session_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/routes/kyb_guard.dart';
import '../support/fake_address_locator.dart';
import 'package:wineshare_pro/view/page/settings/blocked_users_page.dart';

class _FakeStorage extends MediaStorage {}

void _loadFr() => Localization.load(
  const Locale('fr', 'FR'),
  translations: Translations(
    jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync())
        as Map<String, dynamic>,
  ),
);

/// Gardes de l'app : `IsConnectedGuard` et `PermissionGuard` répondent aussitôt, `PhoneIsSetGuard` et `KybGuard`
/// lisent Firestore (réponse différée, comme sur l'appareil).
class _Pass
    implements
        IsConnectedGuard,
        PhoneIsSetGuard,
        PermissionGuard,
        KybGuard,
        IsNotConnectedGuard {
  _Pass({this.delay = Duration.zero});
  final Duration delay;
  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    resolver.next(true);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Vrai routeur de l'app ; seule la coquille `LoggedUserAppCorePage` du skeleton (Firebase, FCM, CGU) est remplacée par un `AutoRouter` nu.
class _TestAppRouter extends AppRouter {
  _TestAppRouter(_Pass fast, _Pass slow)
    : super(
        isConnectedGuard: fast,
        phoneIsSetGuard: slow,
        permissionGuard: fast,
        kybGuard: slow,
        isNotConnectedGuard: fast,
      );

  @override
  Map<String, PageFactory> get pagesMap => {
    ...super.pagesMap,
    LoggedUserAppCoreRoute.name:
        (data) => MaterialPageX<dynamic>(
          routeData: data,
          child: const Material(child: AutoRouter()),
        ),
    EstablishmentTabRoute.name:
        (data) => MaterialPageX<dynamic>(
          routeData: data,
          child: const Scaffold(body: Text('onglet-etablissement')),
        ),
  };
}

class _FakeFirebase extends FirebasePlatform {
  final _app = FirebaseAppPlatform(
    '[DEFAULT]',
    const FirebaseOptions(
      apiKey: 'k',
      appId: 'a',
      messagingSenderId: 'm',
      projectId: 'p',
    ),
  );
  @override
  List<FirebaseAppPlatform> get apps => [_app];
  @override
  FirebaseAppPlatform app([String name = '[DEFAULT]']) => _app;
  @override
  Future<FirebaseAppPlatform> initializeApp({
    String? name,
    FirebaseOptions? options,
  }) async => _app;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    _loadFr();
    FirebasePlatform.instance = _FakeFirebase();
    if (!GetIt.instance.isRegistered<AppModel<Object?>>()) {
      GetIt.instance.registerSingleton<AppModel<Object?>>(initModel());
    }
  });

  Future<_TestAppRouter> pumpApp(WidgetTester tester, Duration delay) async {
    tester.view.physicalSize = const Size(1170, 2532);
    addTearDown(tester.view.reset);
    final router = _TestAppRouter(_Pass(), _Pass(delay: delay));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authUserProvider.overrideWithValue(const Stream.empty()),
          establishmentFormControllerProvider.overrideWith(
            (_) => EstablishmentFormController(
              repo: EstablishmentRepository(FakeFirebaseFirestore()),
              storage: _FakeStorage(),
              locator: FakeAddressLocator(),
            ),
          ),
        ],
        child: MaterialApp.router(
          routerDelegate: router.delegate(),
          routeInformationParser: router.defaultRouteParser(),
          builder: (_, child) {
            final r = GetIt.instance<AppModel<Object?>>().responsive;
            return ResponsiveWrapper.builder(
              BouncingScrollWrapper(child: child!),
              minWidth: r.minWidth,
              maxWidth: r.maxWidth,
              breakpoints: r.breakpoints,
            );
          },
        ),
      ),
    );
    await settle(tester);
    // Comme l'app : 5e item de la barre du shell, puis la carte du profil.
    await tester.tap(find.text('Paramètres'));
    await settle(tester);
    return router;
  }

  String stack(_TestAppRouter r) {
    final inner = r
        .innerRouterOf<StackRouter>(LoggedUserAppCoreRoute.name)
        ?.innerRouterOf<StackRouter>(ProfileParentRoute.name);
    return 'url=${r.urlState.url} | historique=${r.navigationHistory.length} | pile=${r.stack.map((e) => e.name).toList()} | profile=${inner?.stack.map((e) => e.name).toList()}';
  }

  /// Les écrans enfants du routeur `profile` ouverts depuis les Paramètres : (nom, ce qui les ouvre, ce qui les identifie).
  final screens = <(String, Finder Function(), Finder Function())>[
    (
      'Mon compte',
      () => find.byType(SettingsCellule).first,
      () => find.text('Votre prénom'),
    ),
    (
      'Utilisateurs bloqués',
      () => find.text('Utilisateurs bloqués'),
      () => find.byType(BlockedUsersPage),
    ),
  ];

  for (final (name, opener, marker) in screens) {
    {
      testWidgets(
        '« $name » (gardes à 300 ms) : trois allers-retours avec la flèche, les Paramètres reviennent à chaque fois',
        (tester) async {
          final router = await pumpApp(
            tester,
            const Duration(milliseconds: 300),
          );
          for (var i = 1; i <= 3; i++) {
            await tester.tap(opener());
            await settle(tester);
            expect(
              marker(),
              findsOneWidget,
              reason: 'aller $i : ${stack(router)}',
            );

            await tester.tap(find.byType(ButtonBack));
            await settle(tester);
            expect(
              find.text('Sécurité du compte'),
              findsOneWidget,
              reason:
                  'retour $i : les Paramètres doivent être de nouveau affichés (pas une page vide) ; ${stack(router)}',
            );
          }
        },
      );
    }
  }
}
