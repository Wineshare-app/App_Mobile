# WineShare Pro — application des établissements

Application Flutter, iOS et Android, destinée aux établissements présents sur WineShare (bars à
vin, cavistes). Après vérification de son dossier, le professionnel gère sa fiche, sa carte des
vins, ses évènements et ses promotions, répond aux avis, suit ses statistiques d'audience, échange
avec les clients par messagerie et peut souscrire l'offre Premium. Les particuliers utilisent
l'app client (dépôt `client`).

## Dépôts du projet

```
wineshare/
├── client/        app des particuliers
├── pro/           cette app
├── commun/        paquet Dart partagé par les deux apps : thème, widgets, modèles, accès Firestore
├── packages/      paquets internes : coquille d'app, authentification, interface, messagerie…
├── server/        backend Firebase : règles, Cloud Functions, back-office
└── landingpage/   site public
```

L'app référence `commun` et les paquets par chemin local, dans `pubspec.yaml` : `path: ../commun`
et `path: ../packages/<nom>`. Les dépôts se placent donc côte à côte, sous ces noms, dans un même
dossier.

## Pile technique

| Domaine | Choix |
|---|---|
| Flutter | 3.41.9, épinglé par fvm (`.fvmrc`) |
| État | Riverpod (`hooks_riverpod`) |
| Navigation | `auto_route` 5 (`lib/routes/`), avec gardes de connexion, de téléphone, de permissions et de vérification |
| Modèles | `freezed` et `json_serializable`, dans `commun` |
| Traductions | `easy_localization`, `assets/translations/fr-FR.json` |
| Backend | Firebase : Authentication, Firestore, Storage, Cloud Functions (`europe-west9`), Cloud Messaging, Crashlytics, Analytics |
| Abonnement | RevenueCat (`purchases_flutter`) |
| Adresses | API Adresse de la Géoplateforme (IGN) pour les suggestions, géocodeur de la plateforme |
| Messagerie | paquet `kosmos_chat` |

Projet Firebase `wineshare-448aa`, partagé avec l'app client. Identifiant d'application :
`com.wineshare.pro` sur iOS comme sur Android. Android : SDK minimal 24, cible 36. iOS : 15.0
minimum.

Les fichiers de configuration Firebase (`android/app/google-services.json`,
`ios/Runner/GoogleService-Info.plist`, `lib/firebase_options.dart`) sont suivis par Git : ils
identifient le projet et sont publics par nature.

## Organisation

```
lib/
├── main.dart          lancement : modèle de l'app, RevenueCat, monitoring, routeur, thème
├── config/            configuration des paquets (coquille, paramètres, permissions, notifications,
│                      messagerie), thème, mode maintenance
├── controller/        brouillons et envois : fiche, photo de couverture, évènements, promotions,
│                      vins, import de la carte, messagerie
├── model/             dossier de vérification, promotions, vins de la carte, conversations
├── provider/          état : fiche, évènements, carte, avis, statistiques, vérification, Premium,
│                      offre Fondateur, notifications, messages
├── repository/        vérification, évènements, promotions, carte, réponses aux avis,
│                      statistiques, Premium (RevenueCat), adresses
├── routes/            routes auto_route (app_router.dart ; généré : app_router.gr.dart), KybGuard
├── util/              plafonds de l'offre gratuite, import CSV, horaires, périodes de
│                      statistiques, routes des notifications
└── view/
    ├── shell/         barre du bas : Établissement, Évènements & promos, Carte, Messages, Paramètres
    ├── page/          pages par domaine : establishment, events, wine_list, messages, kyb,
    │                  onboarding, premium, notifications, profile, settings, report…
    └── widget/        composants propres au pro
assets/                polices, images, icônes, traductions, modèle CSV de la carte des vins
test/unit/             tests unitaires
test/widget/           tests de widgets
test/support/          doublures partagées par les tests (passerelle Premium, adresses, routeur…)
```

Le thème, les widgets partagés, les modèles et les repositories Firestore viennent de `commun`
(`package:commun/commun.dart`).

## Fonctionnement

**Démarrage.** `Application.launch`, dans le paquet `core_kosmos`, initialise Firebase puis lance
l'app avec le modèle de `initModel()` (`lib/main.dart`). Au lancement, l'app charge
`app_config/metadata` (conditions générales, règles de mot de passe), configure RevenueCat, puis
démarre `MaintenanceGate` : quand le champ `maintenance` de `app_config/metadata` passe à vrai,
l'app affiche l'écran de maintenance. Juste après l'initialisation de Firebase, `initMonitoring` de
`commun` met en place Crashlytics et Analytics.

**Comptes.** Les deux apps partagent Firebase Authentication. Le champ `userType` de `users/{uid}`
(`client` ou `pro`) distingue les comptes, et chaque app refuse la connexion d'un compte de l'autre
type. Connexion par e-mail, par téléphone, par Google, et par Apple sur iOS.

**Accès.** La route `app` passe par quatre gardes, dans cet ordre : connexion, numéro de téléphone
renseigné (comptes Google et Apple), permissions déjà demandées, puis dossier de vérification
approuvé (`KybGuard`). Chaque garde redirige vers son écran : connexion, saisie du téléphone,
permissions ou page `kyb`.

**Vérification de l'établissement.** Le dossier `kyb/{uid}` porte l'identité du gérant, la raison
sociale et trois pièces : pièce d'identité, extrait Kbis, licence IV facultative (PDF, JPEG ou PNG,
15 Mo au plus). Les pièces sont envoyées dans Storage sous `kyb/{uid}/`. Le dossier passe par les
états `PENDING`, `APPROVED` ou `REJECTED` ; la décision se prend dans le back-office (dépôt
`server`). Un dossier refusé affiche le motif et se soumet à nouveau. Aucune donnée du dossier n'est copiée dans
`users/{uid}`.

**Fiche.** Une fois le dossier approuvé, l'inscription se termine par l'étape « Mon établissement »
(informations générales, horaires, visibilité), qui crée la fiche dans `establishments`. L'onglet
Établissement la modifie, et un aperçu la montre telle que la voit un client.

**Adresse.** À partir de 3 caractères, le champ d'adresse propose des suggestions de l'API Adresse
de la Géoplateforme, sans clé ni compte ; une suggestion choisie apporte sa position, sa commune et
son code postal. Une adresse saisie à la main est géocodée par le géocodeur de la plateforme à
l'enregistrement.

**Évènements, promotions, carte des vins.** L'onglet « Évènements & promos » crée et modifie
évènements et promotions (période de validité, seuil d'achat). L'onglet Carte gère les vins un par
un ou par import CSV ; le modèle de fichier est dans `assets/templates/modele-carte-des-vins.csv`.

**Avis et statistiques.** Les avis sont les publications faites sur place par les clients ;
l'établissement y répond par un commentaire. Les statistiques lisent les compteurs
`establishments/{id}/stats`, un document par jour et par mois, écrits par le serveur à partir des
mesures envoyées par l'app client.

**Offre gratuite et Premium.** Les plafonds de l'offre gratuite (évènements, promotions, vins
affichés côté client, photos de la galerie) sont dans `lib/util/quota.dart`. Un établissement est
Premium quand l'entitlement RevenueCat `premium` est actif ou quand sa fiche porte `premium` ; il
n'a alors aucun plafond.

**Notifications.** Cloud Messaging pour les pushs, et fil de notifications internes
(`users/{uid}/notifications`), ouvert par la cloche de l'onglet Établissement. Un tap n'ouvre que
la fiche de l'établissement du compte (`lib/util/notification_route.dart`).

**Messagerie.** Paquet `kosmos_chat`, dans l'onglet Messages ; le profil d'un particulier s'ouvre
en lecture depuis une conversation.

**Monitoring.** Crashlytics enregistre les erreurs du framework et les erreurs asynchrones non
rattrapées, en profile et en release. Analytics est coupé dans les manifestes natifs
(`AndroidManifest.xml`, `Info.plist`) et ne s'active qu'avec `ANALYTICS_ENABLED`.

## Abonnement Premium (RevenueCat)

`lib/repository/premium_gateway.dart` est le seul fichier qui appelle le SDK RevenueCat. L'identité
RevenueCat suit le compte Firebase : `logIn(uid)` à la connexion et à la reprise de session,
`logOut()` à la déconnexion.

L'offre courante du projet RevenueCat porte trois packages, tous sur l'entitlement `premium` :
`$rc_monthly` (mensuel), `$rc_annual` (annuel) et `$rc_custom_founder` (Fondateur). L'écran
Premium affiche une carte par formule présente dans l'offre ; une période d'essai éventuelle vient
du store. La formule Fondateur n'est proposée qu'avant la date `kFounderOfferEnd` et tant que le nombre de
fiches fondatrices reste sous `kFounderSeats` (`lib/provider/founder_provider.dart`) ; le serveur
pose `founder` sur la fiche après l'achat, et le badge « Établissement fondateur » reste acquis.

Les clés publiques du SDK passent par `--dart-define` : `RC_API_KEY_ANDROID` (clé Google Play) et
`RC_API_KEY_IOS` (clé App Store). Une clé du Test Store RevenueCat (préfixe `test_`) sert aux
essais en debug, avec des achats simulés ; elle n'est pas prise en compte dans une build release.

Sans clé, le SDK n'est pas configuré et aucun appel RevenueCat n'est fait : l'écran Premium
présente les avantages de l'offre, et « Souscrire » comme « Restaurer un abonnement » affichent
« Bientôt disponible ». Une fiche déjà `premium` reste reconnue comme Premium.

Les tests n'utilisent jamais le SDK : `premiumGatewayProvider` y est remplacé par
`test/support/fake_premium_gateway.dart`.

## Valeurs injectées à la build

Passées par `--dart-define`, jamais écrites dans le dépôt.

| Nom | Lu dans | Rôle |
|---|---|---|
| `RC_API_KEY_ANDROID` | `lib/repository/premium_gateway.dart` | Clé publique RevenueCat pour Android |
| `RC_API_KEY_IOS` | `lib/repository/premium_gateway.dart` | Clé publique RevenueCat pour iOS |
| `ANALYTICS_ENABLED` | `lib/main.dart` | `true` active Firebase Analytics |

Sans `ANALYTICS_ENABLED=true`, Analytics reste coupé ; son activation suppose Google Analytics
activé dans le projet Firebase, et les fichiers de configuration téléchargés ensuite.

```bash
fvm flutter run \
  --dart-define=RC_API_KEY_ANDROID=<clé Google Play> \
  --dart-define=RC_API_KEY_IOS=<clé App Store> \
  --dart-define=ANALYTICS_ENABLED=true
```

## Signature Android

La signature de release lit `android/key.properties`, fichier hors Git :

```properties
storeFile=<chemin du keystore, absolu ou relatif à android/app>
storePassword=<mot de passe du keystore>
keyAlias=<alias de la clé>
keyPassword=<mot de passe de la clé>
```

Le keystore reste lui aussi hors Git. Sans `key.properties`, une build release locale est signée
avec la clé de debug : elle s'installe pour les essais, mais n'est pas publiable.

**JDK.** Les builds Android utilisent un JDK 17 en version 17.0.8 ou plus. Flutter prend par défaut
celui d'Android Studio ; un autre JDK se désigne avec `fvm flutter config --jdk-dir=<chemin du JDK>`.

## App Check

App Check fait joindre aux requêtes Firebase un jeton attestant qu'elles viennent de l'app. Le bloc
d'activation est dans `lib/main.dart`, en commentaire dans `initModel()`, au sein de
`excuteAfterFirebaseInitialized`, que `core_kosmos` appelle juste après l'initialisation de
Firebase : Play Integrity sur Android et App Attest sur iOS en release, fournisseurs de debug en
mode debug.

Pour l'activer :

1. Ajouter `firebase_app_check` dans `pubspec.yaml`, dans la série qui suit la version de
   `firebase_core` résolue dans `pubspec.lock` : `firebase_core` 4.x va avec `firebase_app_check`
   0.4.x (`firebase_app_check: ^0.4.3`). Puis `fvm flutter pub get`, et `pod install` dans `ios/`.
   Les fournisseurs s'écrivent `providerAndroid: AndroidPlayIntegrityProvider()` et
   `providerApple: AppleAppAttestProvider()`.
2. Décommenter le bloc et ses imports dans `lib/main.dart`.
3. iOS : ajouter la capacité App Attest à la cible Runner (Xcode, Signing & Capabilities). Elle
   écrit dans `Runner.entitlements` la clé `com.apple.developer.devicecheck.appattest-environment`,
   à mettre à `production`. App Attest demande iOS 14 ; le minimum de l'app est iOS 15.
4. Console Google Cloud du projet : activer les API Firebase App Check et Play Integrity.
   Console Firebase, App Check : enregistrer l'app Android `com.wineshare.pro` avec Play
   Integrity, après avoir ajouté à l'app Firebase l'empreinte SHA-256 de son certificat de
   signature (celle de la clé de signature de l'app, visible dans la Play Console) ; enregistrer
   l'app iOS avec App Attest.
5. Debug : au premier lancement, le jeton de debug s'affiche dans les journaux (Logcat sur
   Android, console Xcode sur iOS). L'ajouter dans la console Firebase : App Check, Applications,
   menu de l'app, Gérer les jetons de débogage.

Les SDK Firebase joignent alors le jeton à chaque requête Firestore, Storage et Cloud Functions.
L'application de la vérification côté backend est décrite dans le README du dépôt `server`,
section App Check. Ordre de mise en place : publier la version de l'app qui active App Check,
suivre dans la console la part de requêtes vérifiées, puis appliquer la vérification ; une fois
celle-ci appliquée, une version de l'app sans App Check voit ses requêtes refusées.

## Génération de code

Les routes se déclarent dans `lib/routes/app_router.dart`. Le fichier généré
`lib/routes/app_router.gr.dart` est suivi par Git et se régénère après toute modification des
routes :

```bash
fvm dart run build_runner build --delete-conflicting-outputs
```

Les modèles freezed et json sont dans `commun` et se génèrent depuis `commun` (voir son README).

L'écran de lancement et l'icône se configurent dans `pubspec.yaml` et se régénèrent par
`fvm dart run flutter_native_splash:create` et `fvm dart run flutter_launcher_icons`.

## Commandes

```bash
fvm install                                                   # Flutter de .fvmrc
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs  # routes
fvm flutter analyze
fvm flutter test
fvm flutter run
fvm flutter build apk --release                               # Android, APK
fvm flutter build appbundle --release                         # Android, Play Store
fvm flutter build ios --release                               # iOS
fvm flutter build ipa --release                               # iOS, archive App Store
```

Les builds de release prennent les mêmes `--dart-define` que `flutter run`. La version, nom et
numéro de build, vient de `version` dans `pubspec.yaml`, sur Android comme sur iOS.
