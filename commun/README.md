# commun — code partagé de WineShare

Paquet Dart et Flutter partagé par l'app client (dépôt `client`) et l'app pro (dépôt `pro`) :
thème, widgets, modèles, accès Firestore et Storage, monitoring. Les deux apps l'importent par
`package:commun/commun.dart`.

## Place dans le projet

```
wineshare/
├── client/        app des particuliers
├── pro/           app des établissements
├── commun/        ce paquet
├── packages/      paquets internes (coquille d'app, interface, paramètres…)
├── server/        backend Firebase
└── landingpage/   site public
```

Les apps le déclarent par chemin local (`commun: path: ../commun` dans leur `pubspec.yaml`), et
`commun` déclare de même six paquets de `packages/` : `core_kosmos`, `ui_kosmos_v4`, `skeleton`,
`settings_kosmos`, `package_signalement`, `permissionrequest` (`path: ../packages/<nom>`). Une
modification de `commun` est prise en compte par les apps à leur prochaine build, sans étape de
publication.

Flutter 3.41.9, épinglé par fvm (`.fvmrc`), comme les apps.

## Organisation

```
lib/
├── commun.dart        point d'entrée : exporte tout ce qui suit
├── ui/theme/          thème : couleurs WsColor, textes WsText, dimensions WsDimens, icônes WsGlyphs,
│                      clés WsThemeKeys, thème complet buildWsAppTheme()
├── ui/widgets/        widgets Ws* partagés
├── models/            modèles freezed et json : compte, adresse, établissement, vin, promotion,
│                      évènement, publication et médias, commentaire, profil public, badges,
│                      notification
├── repository/        accès Firestore et Storage : utilisateurs, publications, commentaires,
│                      abonnements, établissements, vins, évènements, notifications, médias
├── controller/        logique du fil et du profil (FeedController, ProfileController)
├── consts/            noms des collections Firestore (FsCollections)
├── enums/             libellés d'adresse
├── monitoring/        Crashlytics et Analytics (initMonitoring)
└── utils/             âge minimal, code de parrainage, distances, temps relatif, utilisateur de
                       messagerie, nouvelle tentative
assets/fonts/          Merriweather Sans Bold (licence OFL, fichier joint) et police d'icônes WsIcons
assets/icons/          icônes SVG en couleurs
tool/ws_icons/         génération de la police WsIcons à partir des SVG
test/                  tests par domaine : widgets, modèles, repositories, contrôleurs, thème, utils
```

## Contenu

**Thème.** `buildWsAppTheme()` (`lib/ui/theme/ws_theme.dart`) construit le thème complet, en
mode clair, et l'enregistre pour les paquets : boutons, champs, alertes, interrupteurs, cellules de
paramètres, pages d'authentification, signalement, permissions. Chaque app l'appelle depuis son
`lib/config/theme.dart` et y ajoute ses thèmes de messagerie. Les couleurs, styles de texte et
dimensions des deux apps passent par `WsColor`, `WsText` et `WsDimens`. Les titres utilisent
Merriweather Sans Bold, le corps de texte Poppins, embarquée par chaque app.

**Widgets.** En-têtes, barre d'onglets, onglets de section, puces, dialogues et feuilles, bandeau
hors ligne, mur de connexion ; carte de publication, commentaires, notation, avatar, visionneuse de
médias ; caméra, recadrage, aperçu vidéo, choix de l'établissement et du vin ; en-tête de profil,
statistiques, badges, dégustations ; lignes de vin, avis, promotions, évènements ; fil, carte et
cloche de notifications. Les widgets ne dépendent ni du routeur ni de Riverpod : leurs libellés et
leurs actions arrivent en paramètres, la navigation et les traductions restent dans chaque app.
Seuls les libellés d'adresse (`app.address.*`) se lisent dans le fichier de traductions de l'app.

**Modèles et données.** Les modèles freezed décrivent les documents Firestore, et les repositories
les lisent et les écrivent ; `FsCollections` nomme les collections. Les deux apps passent par ces
repositories pour les données qu'elles partagent : comptes, publications, établissements, vins,
évènements, notifications.

**Monitoring.** `initMonitoring` s'appelle après l'initialisation de Firebase : Crashlytics est
actif en profile et en release, et coupé en debug ; Analytics ne s'active que si l'app passe
`analyticsEnabled` à vrai (valeur `ANALYTICS_ENABLED` de l'app).

## Génération de code

Les fichiers générés des modèles (`*.freezed.dart`, `*.g.dart`) sont suivis par Git. Ils se
génèrent depuis ce dépôt, avec les dépendances de génération déclarées ici, et jamais depuis une
app :

```bash
fvm dart run build_runner build --delete-conflicting-outputs
```

Les options de `json_serializable` sont dans `build.yaml`.

La police d'icônes `assets/fonts/WsIcons.ttf` et la classe `WsGlyphs`
(`lib/ui/theme/ws_glyphs.dart`) se régénèrent ensemble à partir de `tool/ws_icons/svg/`, avec
Node.js ; la procédure est dans `tool/ws_icons/README.md`.

## Dépendances fixées

Le `pubspec.yaml` fixe `file_picker`, `map_launcher` et `html` dans `dependency_overrides` : ces
dépendances transitives de `ui_kosmos_v4` sont ainsi résolues aux versions retenues par les apps
quand `commun` est résolu seul (tests, génération). Dans une app, ce sont les contraintes de l'app
qui s'appliquent.

Comme pour tout paquet, `pubspec.lock` n'est pas suivi par Git.

## Commandes

```bash
fvm flutter pub get
fvm dart run build_runner build --delete-conflicting-outputs   # modèles
fvm flutter analyze
fvm flutter test
```

Les tests de repositories tournent sur `fake_cloud_firestore` et des doublures, sans projet
Firebase.
