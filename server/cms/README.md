# WineShare — back-office (CMS)

Back-office de l'application, construit avec FireCMS 3 (`@firecms/core`, `@firecms/firebase`,
`@firecms/ui`, licence MIT), React 19, Vite 6, Tailwind CSS 4 et TypeScript. Il est publié sur
Firebase Hosting, cible `cms` (site `wineshare-cms`). Il sert à gérer les établissements
partenaires, leurs évènements et leurs cartes des vins, les articles du blog et les dossiers
KYB des professionnels, et à consulter les comptes.

## Accès

Connexion avec un compte Google ou par e-mail et mot de passe. L'accès est réservé aux comptes
dont le jeton porte le claim personnalisé `admin` égal au booléen `true`. Les règles Firestore
et Storage (`isAdmin()`) et l'appelable `createProAccount` appliquent la même condition ;
l'interface ne fait que refléter ce droit.

Donner ou retirer le droit d'administrateur, avec les identifiants par défaut de l'application :

```bash
gcloud auth application-default login
gcloud auth application-default set-quota-project wineshare-448aa
npm run set-admin -- adresse@exemple.fr              # donner
npm run set-admin -- adresse@exemple.fr --revoke     # retirer
```

Le compte doit déjà exister dans Firebase Authentication : une première connexion au
back-office avec Google le crée (l'accès est alors refusé, faute de claim). Après
`set-admin`, la personne se reconnecte : le claim est relu à chaque connexion.

## Contenu

| Entrée | Collection | Dans le CMS |
|---|---|---|
| Établissements partenaires | `establishments`, `partner == true` | Lecture, création, modification, suppression ; onglets « Carte des vins » et « Accès du professionnel » |
| Établissements Premium | `establishments`, `premium == true` | Lecture, modification |
| Tous les établissements | `establishments` | Lecture, modification |
| Évènements partenaires | `events`, `partner == true` | Lecture, création, modification, suppression |
| Articles du blog | `articles` | Lecture, création, modification, suppression |
| Comptes | `users` | Lecture |
| Dossiers KYB | `kyb` | Lecture ; décision dans l'onglet « Examen » |

La page d'accueil affiche les compteurs principaux (comptes, établissements, évènements à venir,
articles, publications), calculés par des requêtes d'agrégation.

**Carte des vins.** L'onglet importe un fichier CSV (séparateur et encodage détectés, import
entier ou refusé à la première ligne en défaut) et ajoute les vins à la fin de la carte de la
fiche, par lots.

**Accès du professionnel.** L'onglet crée le compte du professionnel d'une fiche, ou lui renvoie
son invitation, par l'appelable `createProAccount` (région `europe-west9`). Le professionnel reçoit
aussitôt par e-mail (MailerSend) son adresse de connexion et un lien d'une heure pour choisir
lui-même son mot de passe ; aucun mot de passe n'est affiché ni transmis. Si le lien expire, il
utilise « Mot de passe oublié » dans l'app, ou l'administrateur renvoie l'invitation.

**Enregistrement.** Le CMS calcule `nameNormalized` et `updatedAt` des fiches, recopie le nom, la
ville et l'adresse de la fiche dans un évènement (enregistrement refusé si la fiche n'existe
pas), vérifie la cohérence d'un évènement (gratuit ou payant en points, fin après début) et
n'accepte dans le HTML des articles que les balises `<p>`, `<br>`, `<b>` et `<strong>`. Les champs que le CMS
ne connaît pas sont conservés à la modification. Les listes filtrées s'appuient sur les index
composites déclarés dans `firestore.indexes.json`.

## Dossiers KYB

L'onglet « Examen » montre le dossier, ouvre et télécharge les pièces
(`kyb/{uid}/identity`, `kbis`, `license4`), lues avec l'identité de l'administrateur
(`getBlob`), et propose sur un dossier en attente « Accepter » ou « Refuser » (motif
obligatoire). Seuls `kybStatus`, `rejectionReason`, `reviewedAt` et `reviewedBy` sont écrits.

- **CORS du bucket** : `storage-cors.json` autorise l'origine du CMS et les en-têtes que le SDK
  Storage envoie. Il s'applique au bucket du projet, depuis le dossier `server/` :
  `gcloud storage buckets update gs://wineshare-448aa.firebasestorage.app --cors-file=cms/storage-cors.json --project wineshare-448aa`.
- **Professionnels existants** : `npm run kyb:backfill` liste à blanc, et
  `npm run kyb:backfill -- --apply` crée un dossier validé « repris » pour chaque professionnel
  qui a déjà une fiche et pas encore de dossier ; un dossier existant n'est jamais remplacé.

## App Check

App Check permet à Firebase de n'accepter que les requêtes venues du CMS d'origine. Pour
l'activer :

1. Créer une clé de site reCAPTCHA Enterprise pour les domaines `wineshare-cms.web.app`,
   `wineshare-cms.firebaseapp.com` et `localhost`.
2. Console Firebase, App Check, Applications : enregistrer l'application web du CMS avec le
   fournisseur reCAPTCHA Enterprise et cette clé.
3. Dans `src/App.tsx`, appeler `initializeAppCheck` dans `onFirebaseInit`, hors mode émulateur :

   ```ts
   import { initializeAppCheck, ReCaptchaEnterpriseProvider } from "firebase/app-check";

   initializeAppCheck(app, {
     provider: new ReCaptchaEnterpriseProvider(import.meta.env.VITE_RECAPTCHA_ENTERPRISE_SITE_KEY),
     isTokenAutoRefreshEnabled: true,
   });
   ```

4. Renseigner `VITE_RECAPTCHA_ENTERPRISE_SITE_KEY` dans `.env.production.local` (ignoré par Git),
   puis publier le CMS.

En développement, le SDK utilise un jeton de débogage : il s'affiche dans la console du
navigateur au premier chargement et s'ajoute dans la console Firebase (App Check, Applications,
Gérer les jetons de débogage). `storage-cors.json` laisse passer l'en-tête `X-Firebase-AppCheck`.

Le CMS lit Firestore et Storage et appelle des Cloud Functions : il doit envoyer ses jetons avant
que la vérification soit appliquée côté backend (`../README.md`, section App Check).

## Configuration

La compilation lit `cms/.env` (ignoré par Git) : copier `.env.example` et y reporter la
configuration de l'application web Firebase du CMS, obtenue par
`firebase apps:sdkconfig WEB <identifiant de l'application> --project wineshare-448aa`. Ces
valeurs sont publiques par nature : elles partent dans le navigateur.

Le domaine du site doit figurer parmi les domaines autorisés de Firebase Authentication
(console Firebase, Authentication, Paramètres) pour la connexion Google.

## Essai sur les émulateurs

Java 21 ou plus est requis par les émulateurs.

```bash
npm ci
npm run emulators         # terminal 1 : Auth 9099, Firestore 8080, Storage 9199, règles du dépôt
npm run seed:emulators    # terminal 2 : comptes et données de démonstration
npm run dev:emulators     # terminal 3 : http://localhost:5174
```

Les comptes de démonstration (administrateur, professionnels avec un dossier KYB validé, en
attente ou absent, client) et leurs mots de passe sont dans `scripts/seed-emulators.mjs`. Le mode
`emulator` (`.env.emulator`) ne sert qu'à cet usage : un build de production ne s'adresse
jamais aux émulateurs.

## Organisation

```
src/
├── main.tsx, App.tsx     point d'entrée, authentification, collections et vues
├── Dashboard.tsx         page d'accueil (compteurs)
├── firebase_config.ts    configuration web Firebase, lue dans .env
├── collections/          établissements, évènements, articles, comptes, dossiers KYB, onglets
└── lib/                  droit admin, contrôles d'enregistrement, CSV des cartes, KYB, accès pro
scripts/
├── set-admin.mjs         droit d'administrateur (claim admin)
├── kyb-backfill.mjs      dossiers KYB des professionnels existants
└── seed-emulators.mjs    données des émulateurs
```

## Tests

`npm test` lance les tests unitaires (`node --test`, fonctions de `src/lib/`) et `npm run build`
vérifie les types avant la compilation. Les règles Firestore et Storage que le CMS utilise sont
testées dans `../rules-tests/`.

## Commandes

```bash
npm ci
npm run dev       # serveur de développement
npm test          # tests unitaires
npm run build     # vérification TypeScript, puis build dans dist/

# Publication (depuis server/ ; la compilation est lancée par le déploiement)
firebase deploy --only hosting:cms --project wineshare-448aa
```
