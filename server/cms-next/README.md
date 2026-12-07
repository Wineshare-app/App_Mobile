# WineShare — back-office (CMS Next.js)

Réécriture du back-office (`../cms`, FireCMS) en Next.js (App Router), React 19, Tailwind CSS 4
et TypeScript, avec le design de l'app mobile (couleurs, Poppins / Merriweather Sans, boutons
pilule). Pensé pour Vercel. Mêmes données, mêmes règles Firestore/Storage, même SDK client
Firebase que l'ancien CMS — rien ne change côté backend.

Gère les établissements partenaires, leurs évènements et leurs cartes des vins, les articles du
blog et les dossiers KYB des professionnels, et donne un accès en lecture aux comptes et aux
pré-inscriptions pros.

## Accès

Connexion avec un compte Google ou par e-mail et mot de passe. L'accès est réservé aux comptes
dont le jeton porte le claim personnalisé `admin` égal au booléen `true`. Les règles Firestore et
Storage (`isAdmin()`) et l'appelable `createProAccount` appliquent la même condition ;
l'interface ne fait que refléter ce droit — **c'est elles, pas le code ci-dessous, qui protègent
réellement les données**.

Donner ou retirer le droit d'administrateur :

```bash
gcloud auth application-default login
gcloud auth application-default set-quota-project wineshare-448aa
npm run set-admin -- adresse@exemple.fr              # donner
npm run set-admin -- adresse@exemple.fr --revoke     # retirer
```

Le compte doit déjà exister dans Firebase Authentication (une première connexion Google le crée,
l'accès reste refusé faute de claim). Après `set-admin`, la personne se reconnecte : le claim est
relu à chaque connexion.

## Contenu

| Entrée | Collection | Ici |
|---|---|---|
| Établissements partenaires | `establishments`, `partner == true` | Lecture, création, modification, suppression ; panneaux « Carte des vins » et « Accès du professionnel » |
| Établissements Premium | `establishments`, `premium == true` | Lecture, modification |
| Tous les établissements | `establishments` | Lecture, modification |
| Évènements partenaires | `events`, `partner == true` | Lecture, création, modification, suppression |
| Articles du blog | `articles` | Lecture, création, modification, suppression |
| Comptes | `users` | Lecture |
| Dossiers KYB | `kyb` | Lecture ; décision sur la fiche |
| Pré-inscriptions pros | `proWaitlist` | Lecture |

La page d'accueil affiche les mêmes compteurs que l'ancien CMS (comptes, établissements,
évènements à venir, articles, publications), par des requêtes d'agrégation `count()`.

La logique métier (`src/lib/kyb.ts`, `wine_csv.ts`, `event_denorm.ts`, `article_body.ts`,
`normalize.ts`, `pro_access.ts`) est portée telle quelle depuis `../cms/src/lib` : mêmes règles,
mêmes tests (`npm test`).

## Configuration

`.env.local` (ignoré par Git) : copier `.env.local.example` et y reporter la configuration de
l'application web Firebase, obtenue par `firebase apps:sdkconfig WEB <appId> --project
wineshare-448aa` — **la même app web que l'ancien CMS**, ces valeurs sont publiques par nature.

## CORS du bucket Storage (pièces KYB)

Les pièces KYB sont lues avec `getBlob` (jamais d'URL publique) : le navigateur doit pouvoir lire
la réponse, ce que `storage-cors.json` (`../cms/storage-cors.json`) n'autorise aujourd'hui que
pour les domaines Firebase Hosting de l'ancien CMS. **Avant de déployer ce back-office sur
Vercel, ajoutez son domaine (production et, si besoin, les URL de prévisualisation) à ce fichier**
puis réappliquez-le (depuis `server/`) :

```bash
gcloud storage buckets update gs://wineshare-448aa.firebasestorage.app --cors-file=cms/storage-cors.json --project wineshare-448aa
```

## Déploiement (Vercel)

```bash
npx vercel link      # une fois, associe ce dossier à un projet Vercel
npx vercel env add   # NEXT_PUBLIC_FIREBASE_* (valeurs ci-dessus), pour chaque environnement
npx vercel --prod
```

Le domaine du site (celui de Vercel) doit aussi figurer parmi les domaines autorisés de Firebase
Authentication (console Firebase, Authentication, Paramètres) pour la connexion Google.

## Organisation

```
src/
├── app/                       routes (App Router) : login, tableau de bord, chaque collection
├── components/ui/             briques communes (Button, Card, Table, Dialog, champs…)
├── components/<domaine>/      formulaires et panneaux propres à une collection
└── lib/                       droit admin, Firebase, contrôles d'enregistrement, CSV, KYB, accès pro
scripts/
└── set-admin.mjs              droit d'administrateur (claim admin)
```

`npm run kyb:backfill` et `npm run seed:emulators` de l'ancien CMS restent utilisables tels quels
depuis `../cms` (scripts Node indépendants de FireCMS, rien à porter).

## Tests

`npm test` lance les tests unitaires portés (`node --test`, fonctions de `src/lib/`) ; `npm run
typecheck` et `npm run build` vérifient les types. Les règles Firestore et Storage sont testées
dans `../rules-tests/`.

## Commandes

```bash
npm install
npm run dev         # serveur de développement
npm test            # tests unitaires
npm run typecheck   # TypeScript seul
npm run build       # build de production (Next.js)
```
