# WineShare — application client

Application Flutter, iOS et Android, du réseau social WineShare. L'utilisateur partage ses
dégustations (photo ou vidéo, vin, note, établissement), suit d'autres amateurs, découvre les
établissements, leur carte des vins, leurs évènements et leurs promotions, lit le blog et échange
par messagerie. Les établissements gèrent leur fiche depuis l'app pro (dépôt `pro`).

## Dépôts du projet

```
wineshare/
├── client/        cette app
├── pro/           app des établissements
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
| Navigation | `auto_route` 5 (`lib/routes/`), avec gardes de connexion |
| Modèles | `freezed` et `json_serializable`, dans `commun` |
| Traductions | `easy_localization`, `assets/translations/fr-FR.json` |
| Backend | Firebase : Authentication, Firestore, Storage, Cloud Functions (`europe-west9`), Cloud Messaging, Crashlytics, Analytics |
| Recherche | Algolia, en complément du filtre local |
| Cartes | Google Maps (`google_maps_flutter`) |
| Messagerie | paquet `kosmos_chat` |

Projet Firebase `wineshare-448aa`, partagé avec l'app pro. Identifiant d'application :
`com.wineshare.client` sur iOS comme sur Android. Android : SDK minimal 24, cible 36. iOS : 15.0
minimum.

Les fichiers de configuration Firebase (`android/app/google-services.json`,
`ios/Runner/GoogleService-Info.plist`, `lib/firebase_options.dart`) sont suivis par Git : ils
identifient le projet et sont publics par nature.

## Organisation

```
lib/
├── main.dart          lancement : modèle de l'app, monitoring, routeur, thème
├── config/            configuration des paquets (coquille, paramètres, permissions, notifications,
│                      messagerie), thème, recherche, mode maintenance
├── controller/        publication, messagerie
├── model/, models/    conversations, amitiés, articles du blog
├── provider/          état : fil, publication, profil, explorer, recherche, évènements, blog,
│                      réseau, messages, notifications, récompenses
├── repository/        amis, récompenses, passerelle de recherche Algolia
├── routes/            routes auto_route (app_router.dart ; généré : app_router.gr.dart)
├── util/              actions (publication, profil, réseau, compte), routes des notifications,
│                      horaires, statistiques d'audience
└── view/
    ├── shell/         barre d'onglets : Accueil, Évènements, Explorer, Blog, Profil
    ├── page/          pages par domaine : home, publish, explore, establishment, events,
    │                  promotions, blog, profile, messages, notifications, onboarding, settings…
    └── widget/        composants propres au client
assets/                polices, images, icônes, traductions
test/unit/             tests unitaires
test/widget/           tests de widgets
```

Le thème, les widgets partagés, les modèles et les repositories Firestore viennent de `commun`
(`package:commun/commun.dart`).

## Fonctionnement

**Démarrage.** `Application.launch`, dans le paquet `core_kosmos`, initialise Firebase puis lance
l'app avec le modèle de `initModel()` (`lib/main.dart`) : configuration des paquets, puis, juste
après l'initialisation de Firebase, `initMonitoring` de `commun`. `MaintenanceGate` écoute
`app_config/metadata` : quand le champ `maintenance` passe à vrai, l'app affiche l'écran de
maintenance ; elle revient à l'accueil quand il repasse à faux.

**Comptes.** Les deux apps partagent Firebase Authentication. Le champ `userType` de `users/{uid}`
(`client` ou `pro`) distingue les comptes, et chaque app refuse la connexion d'un compte de l'autre
type. Connexion par e-mail, par téléphone, par Google, et par Apple sur iOS. Après l'inscription :
complétion du profil, code de parrainage, puis demande des permissions.

**Lecture invitée.** Le fil, les profils publics, les fiches d'établissement, les évènements, les
promotions et les articles se lisent sans compte. Publier, aimer, commenter, suivre ou écrire passe
par `requireLogin` (`lib/util/require_login.dart`), qui présente le mur de connexion.

**Données.** Firestore porte les comptes (`users`, avec abonnements, likes, notifications et
récompenses en sous-collections), les publications (`posts`, commentaires dans la sous-collection
`commentary`), les établissements, les vins, les évènements, les promotions et les articles. Les
médias publiés sont dans Storage, sous `posts/{uid}/`. Les badges, les notifications internes, les
récompenses et les statistiques d'audience sont écrits par les Cloud Functions du dépôt `server`,
jamais par l'app.

**Fil et publication.** Le fil réunit toutes les publications, de la plus récente à la plus
ancienne, par pages de 20 ; la première page se met à jour en temps réel. La publication enchaîne
capture ou galerie, recadrage, aperçu vidéo (60 secondes au plus), puis le formulaire :
établissement proposé s'il est à moins de 200 m, vin, note et texte. Une vidéo se lit d'abord par
le flux HLS que le serveur ajoute à la publication, sinon par son fichier Storage.

**Explorer et recherche.** L'Explorer présente établissements, vins et promotions, en liste ou sur
la carte, avec des filtres et des tris appliqués dans l'app. Quand Algolia est configuré, sa
correspondance de texte (fautes de frappe, variantes) s'ajoute au filtre local de l'Explorer et de
« Mon réseau » ; sans configuration, ou sans réponse sous 4 secondes, le filtre local s'applique
seul. Index : `wineshare_establishments`, `wineshare_wines`, `wineshare_users`, alimentés par le
serveur.

**Notifications.** Cloud Messaging pour les pushs, notifications locales au premier plan, et fil de
notifications internes (`users/{uid}/notifications`). Un tap n'ouvre que les routes de la liste
blanche de `lib/util/notification_route.dart` : publication, profil, évènement, établissement.

**Messagerie.** Paquet `kosmos_chat` : conversations, texte, médias, messages vocaux et réactions.
La messagerie et « Mon réseau » (amis, invitations) s'ouvrent depuis le profil.

**Statistiques d'audience.** Les vues de fiche, d'évènement et de promotion, les clics et les
demandes d'itinéraire partent vers la fonction `recordStat`, une fois par session et par cible.
L'app pro les présente à l'établissement.

**Monitoring.** Crashlytics enregistre les erreurs du framework et les erreurs asynchrones non
rattrapées, en profile et en release. Analytics est coupé dans les manifestes natifs
(`AndroidManifest.xml`, `Info.plist`) et ne s'active qu'avec `ANALYTICS_ENABLED`.

## Valeurs injectées à la build

Passées par `--dart-define`, jamais écrites dans le dépôt.

| Nom | Lu dans | Rôle |
|---|---|---|
| `ALGOLIA_APP_ID` | `lib/config/algolia.config.dart` | Identifiant de l'application Algolia |
| `ALGOLIA_SEARCH_KEY` | `lib/config/algolia.config.dart` | Clé de recherche Algolia (« Search-Only API Key »), restreinte aux trois index |
| `ANALYTICS_ENABLED` | `lib/main.dart`, `lib/provider/search_provider.dart` | `true` active Firebase Analytics et les évènements de clic envoyés à Algolia |

Sans l'une des deux valeurs Algolia, l'app n'appelle pas Algolia. La clé fournie est toujours une
clé de recherche, jamais la clé d'administration, qui reste côté serveur. Sans
`ANALYTICS_ENABLED=true`, Analytics reste coupé ; son activation suppose Google Analytics activé
dans le projet Firebase, et les fichiers de configuration téléchargés ensuite.

```bash
fvm flutter run \
  --dart-define=ALGOLIA_APP_ID=<identifiant> \
  --dart-define=ALGOLIA_SEARCH_KEY=<clé de recherche> \
  --dart-define=ANALYTICS_ENABLED=true
```

## Clés Google Maps

La carte de l'Explorer utilise Google Maps. Les clés restent hors du dépôt :

- **Android** : `MAPS_API_KEY_ANDROID=<clé>` dans `android/local.properties`, fichier ignoré par
  Git. `android/app/build.gradle` la passe au manifeste (`manifestPlaceholders`).
- **iOS** : `ios/Flutter/Secrets.xcconfig`, ignoré par Git, à créer sur le modèle de
  `ios/Flutter/Secrets.xcconfig.example` (`MAPS_API_KEY_IOS = <clé>`). `Debug.xcconfig` et
  `Release.xcconfig` l'incluent, `Info.plist` expose la valeur sous `MapsApiKey` et
  `AppDelegate.swift` la transmet au SDK.

Chaque clé se restreint, dans la console Google Cloud, à son SDK et à l'app : nom du paquet et
empreinte du certificat sur Android, identifiant du bundle sur iOS.

## Meta (SDK Facebook, mesure des campagnes)

App Meta `1635285764535731`, app client seulement (`facebook_app_events`). Le jeton client reste hors du dépôt, comme les clés Maps :
`FACEBOOK_CLIENT_TOKEN=<jeton>` dans `android/local.properties`, `FACEBOOK_CLIENT_TOKEN = <jeton>` dans `ios/Flutter/Secrets.xcconfig`
(pour les builds GitHub Actions : secret `FACEBOOK_CLIENT_TOKEN` du dépôt ; sans lui, aucun évènement ne part).

| Évènement | Déclenchement |
|---|---|
| Ouverture et installation | automatique (SDK) |
| `fb_mobile_complete_registration` | fin de la complétion du profil, à l'inscription |
| `wineshare_first_post` | publication d'un compte qui n'avait encore rien publié |
| `wineshare_follow` | suivi d'un membre |

Paramètres de la plateforme Android dans le tableau de bord Meta : paquet `com.wineshare.client`, classe
`com.wineshare.client.MainActivity`, et les clés de hachage de la signature (debug, upload, et surtout la clé de signature
Google Play, celle des installations depuis le store).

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
   Console Firebase, App Check : enregistrer l'app Android `com.wineshare.client` avec Play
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
