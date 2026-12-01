# Paquets internes

Paquets Flutter sur lesquels reposent les deux apps WineShare (`client`, `pro`) et le paquet
partagé `commun`. Ce sont des copies figées des paquets internes, intégrées ici comme code source
ordinaire et versionnées avec le projet : le projet se compile sans accès à aucun autre dépôt.

## Rôle des paquets

| Paquet | Rôle |
|---|---|
| `core_kosmos` | Socle : modèle de l'app (`AppModel`), lancement (`Application.launch`, initialisation de Firebase), configuration des paquets, thème, métadonnées `app_config/metadata`, notifications push, fichiers et images, géolocalisation, extensions et mise à l'échelle de l'interface |
| `ui_kosmos_v4` | Composants d'interface : boutons, champs, sélecteurs, alertes et popups, chargement, lecteurs, curseurs, interrupteurs |
| `skeleton` | Coquille de l'app : pages parentes selon l'état de connexion, connexion, création de compte, connexion par téléphone, complétion du profil, pages légales, gardes `IsConnectedGuard`, `IsNotConnectedGuard`, `PhoneIsSetGuard` |
| `settings_kosmos` | Pages de paramètres et de profil : sections, cellules, sous-pages |
| `kosmos_auth` | Authentification Firebase : e-mail et mot de passe, téléphone, Google, Apple |
| `kosmos_chat` | Messagerie : conversations, messages texte, médias, messages vocaux, réactions (Firestore, statut de présence en Realtime Database) |
| `package_signalement` | Signalement de contenus, avec motifs, enregistré dans la collection Firestore `reports` |
| `permissionrequest` | Écrans de demande de permissions système et garde `PermissionGuard` |

Chaque paquet garde son propre README : clés de configuration, clés de thème, exemples.

## Référencement

Tous les paquets sont des dépendances par chemin local, sans dépôt de paquets distant.

| Utilisé par | Déclaration | Paquets |
|---|---|---|
| `client`, `pro` | `path: ../packages/<nom>` | les huit |
| `commun` | `path: ../packages/<nom>` | `core_kosmos`, `ui_kosmos_v4`, `skeleton`, `settings_kosmos`, `package_signalement`, `permissionrequest` |
| les paquets entre eux | `path: ../<nom>` | voir ci-dessous |

Le dossier `packages/` se place donc à côté de `client`, `pro` et `commun`, sous ce nom.

## Dépendances entre paquets

Toutes par chemin, sans cycle.

| Paquet | Dépend de |
|---|---|
| `core_kosmos` | aucun paquet interne |
| `ui_kosmos_v4` | `core_kosmos` |
| `kosmos_auth` | `core_kosmos` |
| `kosmos_chat` | `core_kosmos`, `ui_kosmos_v4` |
| `package_signalement` | `core_kosmos`, `ui_kosmos_v4` |
| `permissionrequest` | `core_kosmos`, `ui_kosmos_v4` |
| `settings_kosmos` | `core_kosmos`, `ui_kosmos_v4`, `kosmos_auth` |
| `skeleton` | `core_kosmos`, `ui_kosmos_v4`, `kosmos_auth`, `settings_kosmos` |

## Code généré

Le code généré des paquets (`*.g.dart`, `*.freezed.dart`) est inclus et suivi par Git : aucune
génération n'est à lancer dans `packages/`. Les paquets se résolvent au `fvm flutter pub get` de
chaque app ; leurs `pubspec.lock`, comme les dossiers `.dart_tool/` et `build/`, ne sont pas
suivis.

## Modifier un paquet

Une modification se fait directement dans `packages/<nom>` et fait l'objet de son propre commit
dans ce dépôt ; `git log -- <nom>` retrace l'historique d'un paquet. Les apps et `commun` la
prennent en compte à leur prochaine build, sans étape de publication. Un paquet partagé par les
deux apps se vérifie dans l'une et l'autre (`fvm flutter analyze`, `fvm flutter test`).
