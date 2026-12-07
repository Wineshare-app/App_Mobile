# WineShare — backend Firebase

Backend du projet Firebase `wineshare-448aa` : Cloud Functions, règles de sécurité et leurs
tests, back-office (CMS) et outils d'exploitation.

## Contenu

```
functions/              Cloud Functions (TypeScript)
firestore.rules         règles Firestore
firestore.indexes.json  index Firestore et politiques TTL
storage.rules           règles Storage
database.rules.json     règles Realtime Database
rules-tests/            tests des règles, dans les émulateurs
cms/                    back-office FireCMS (Firebase Hosting, cible `cms`), voir cms/README.md
tool/                   scripts d'exploitation : seed, jeu de démonstration, réindexation Algolia, reprises de données
firebase.json           configuration des déploiements et des émulateurs
```

## Cloud Functions

TypeScript, `firebase-functions` 7 (API v2, Cloud Functions de 2e génération sur Cloud Run),
`firebase-admin` 13, Node.js 22. Région `europe-west9`, fixée par `setGlobalOptions` dans
`functions/src/index.ts` ; seule la tâche planifiée `eventReminders` tourne en `europe-west1`.
Les fonctions s'exécutent sous le compte de service App Engine par défaut du projet
(`<projet>@appspot.gserviceaccount.com`, également fixé par `setGlobalOptions`).

`functions/src/index.ts` réexporte les trois index ci-dessous, 48 fonctions en tout. Chaque
traitement est un module `export default`, chargé à la première invocation par les adaptateurs
de `runtime/v2.ts` (`callableAdapter`, `requestAdapter`, `documentCreatedAdapter`…), ce qui
garde court le démarrage à froid.

| Index | Rôle |
|---|---|
| `callables/` | Appels de l'app et du back-office : existence d'une adresse ou d'un numéro, vérification d'adresse, mot de passe oublié, changement d'adresse, suppression de compte, refus d'une demande d'ami, désinscription d'un évènement, statistiques de fiche, création du compte d'un professionnel (back-office) |
| `https_requests/` | Points d'entrée HTTP : webhook Stripe (abonnement Premium), webhook Mux (vidéo prête), formulaires de la landing (contact, demande de suppression de compte, confirmation de suppression) |
| `triggers/` | Réactions aux écritures Firestore : comptes, notifications internes et push, statistiques, XP des badges et points VIP, note des établissements, quotas des fiches non Premium, indexation Algolia, modération des messages (Cloud Natural Language), envoi des vidéos à Mux, cycle de vie des évènements ; rappel d'évènement planifié toutes les heures ; coupe-circuit budgétaire (Pub/Sub `budget-alerts`) |

Les autres dossiers de `functions/src/` portent la logique métier testée unitairement
(`comments/`, `events/`, `moderation/`, `mux/`, `notifications/`, `premium/`, `profile/`,
`quota/`, `reviews/`, `rewards/`, `search/`, `stats/`), le socle d'exécution (`runtime/`),
l'accès Firestore (`database/`, `model/`, `interface/`, `provider/`), les modèles d'e-mails
(`template/`) et la configuration (`config/`).

**Identité.** Les appelables qui agissent sur un compte désigné dans leur charge utile
(`sendEmailVerification`, `changeEmail`, `deleteAccount`) passent par `ownerCallableAdapter`
(`runtime/owner_guard.ts`) : l'uid ou l'adresse visés doivent être ceux du jeton
d'authentification, sinon l'appel est refusé avant le chargement du traitement.
`declineFriendRequest`, `leaveEvent` et `recordStat` lisent l'appelant dans `request.auth`.
`createProAccount` est réservée aux administrateurs ; `addNotification` et `sendChangeEmail`
refusent tout appel.

**Limite de débit.** Chaque appelable est enveloppée par `limitCallable`, et chaque point d'entrée
de la landing par `limitRequest` (`runtime/rate_limit.ts`) : fenêtre d'une minute, 10 appels par
compte ou, sans connexion, par adresse IP. Les plafonds propres à une fonction sont déclarés et
justifiés dans `callables/index.ts`. Les compteurs vivent dans la collection `rate_limits`,
purgée par une politique TTL. Les webhooks authentifient chaque requête (en-tête
signature du corps pour Stripe et pour Mux).

**Administrateurs.** Un compte est administrateur quand son jeton porte le claim personnalisé
`admin` égal au booléen `true`. Le claim se pose et se retire avec `cms/scripts/set-admin.mjs`.
La même condition s'applique aux règles Firestore et Storage (`isAdmin()`), au back-office et à
l'appelable `createProAccount` (`isAdminCaller`).

**Journal.** Le journal passe par `logger` de `runtime/firebase.ts`, qui masque liens d'action,
jetons et clés (`runtime/redact.ts`). Une appelable qui renvoie une erreur ne transmet que son
code à l'appelant (`runtime/v2.ts`).

**Secrets.** Ils sont déclarés dans `functions/src/config/secrets.ts` (`defineSecret`), stockés
dans Secret Manager et liés à chaque fonction par l'option `secrets` de sa déclaration. Ceux
liés aux fonctions déployées :

| Nom | Usage |
|---|---|
| `MAILER_API_KEY` | E-mails transactionnels MailerSend : vérification d'adresse, mot de passe oublié, bienvenue, signalements, formulaires de la landing |
| `ALGOLIA_ADMIN_KEY` | Écriture dans les index Algolia (établissements, vins, comptes) |
| `MUX_TOKEN_ID` | Identifiant d'accès à l'API Mux, création de l'asset d'une vidéo publiée |
| `MUX_TOKEN_SECRET` | Secret associé à `MUX_TOKEN_ID` |
| `MUX_WEBHOOK_SECRET` | Vérification de la signature des webhooks Mux |
| `STRIPE_SECRET_KEY` | Clé secrète Stripe |
| `STRIPE_WEBHOOK_SECRET` | Secret de signature du webhook Stripe (`whsec_…`) |
| `RECAPTCHA_SECRET` | Vérification du reCAPTCHA des formulaires de la landing (contact, pré-inscription, demande de suppression) |

Le code lit un secret par `readSecret` (`config/secrets.ts`) : un secret vide ou non déclaré par la
fonction lève une erreur qui le nomme. `config/secrets_guard.test.ts` vérifie, pour chaque fonction
exportée, que tout secret lu par son code figure dans son option `secrets`.

Pour créer ou changer un secret : `firebase functions:secrets:set NOM --project wineshare-448aa`,
puis redéployer les fonctions qui l'utilisent. Dans l'émulateur, les valeurs se placent dans
`functions/.secret.local` (ignoré par Git). `bash tool/check-secrets.sh` vérifie qu'aucune clé
n'est présente dans les fichiers suivis.

**E-mails.** Les e-mails transactionnels (vérification d'adresse, mot de passe oublié,
bienvenue, signalements, formulaires de la landing) partent par MailerSend. L'expéditeur,
l'adresse de réponse, le destinataire des messages adressés à l'équipe et le nom de l'app
viennent de `app_config/metadata` (`mail.from`, `mail.fromName`, `mail.replyTo`, `contactEmail`,
`appName`), lus par `utils/mail_identity.ts` ; sans adresse configurée, l'envoi s'arrête sur une
erreur explicite. Les modèles d'e-mails sont dans `template/`.

**Paramètres.** `ALGOLIA_APP_ID` est un paramètre de chaîne (`defineString`), avec une valeur par
défaut. `LANDING_URL`, l'URL https de la landing, se place dans `functions/.env.<projet>`
(`functions/.env.wineshare-448aa` pour ce projet, suivi par Git) : les trois points d'entrée de la
landing ne répondent qu'une fois cette variable renseignée, et le lien envoyé par e-mail pointe
toujours vers elle (`runtime/landing_guard.ts`). Les deux formulaires (contact et demande de
suppression) font vérifier leur jeton reCAPTCHA par Google avant tout traitement
(`runtime/recaptcha.ts`) ; un jeton absent ou refusé par Google reçoit une réponse 403. Une
vérification impossible (Google injoignable, secret absent ou refusé) laisse passer le formulaire,
avec une erreur au journal.

**Coupe-circuit budgétaire.** `onBudgetAlert` reçoit les alertes du budget Google Cloud (topic
Pub/Sub `budget-alerts`). Quand la dépense dépasse le plafond, il passe l'app en maintenance
(`app_config/metadata.maintenance`) puis détache la facturation du projet. Un message sans montants
numériques est ignoré.

## Règles de sécurité

Les Cloud Functions passent par l'Admin SDK, auquel ces règles ne s'appliquent pas. Ce qui n'a
pas de clause est refusé : `deleted_users`, `rate_limits`, `accountDeletionRequests`, `stats` et
les autres collections du serveur ne sont accessibles qu'à lui.

**Firestore.**

- Configuration : seul le document `app_config/metadata` est lisible, sans connexion ; aucun
  client n'écrit dans `app_config`.
- Comptes (`users/{uid}`) : lecture réservée aux comptes connectés. Le titulaire crée et modifie
  son document, sauf les champs calculés par le serveur (`badgeXp`, `establishmentCount`), le
  type de compte une fois posé et le solde de points VIP, qui ne peut que baisser. Prénom, nom
  et pseudo sont des textes courts sans balise. Un autre compte ne modifie que les compteurs
  d'abonnés et d'amis, et seulement avec la relation créée ou supprimée dans la même écriture.
  Les sous-collections (métadonnées, « j'aime », abonnements, récompenses, notifications
  internes, réservations) appartiennent au titulaire ; une réservation payante débite le solde
  du coût exact de l'évènement dans la même transaction.
- Catalogue : fiches, cartes des vins, vins, évènements et promotions sont publics en lecture.
  Un professionnel écrit ce qui est rattaché à sa fiche une fois son dossier KYB validé, dans
  la liste des champs prévus. Un administrateur crée, modifie et supprime les fiches et les
  évènements, et importe les cartes des vins. La note et le nombre d'avis d'une fiche sont
  calculés par le serveur.
- Publications et commentaires : publics en lecture, créés par leur auteur dans la forme exacte
  qu'écrivent les apps, modifiés et supprimés par lui seul. Les compteurs (« j'aime », réponses,
  partages) bougent d'une unité par écriture, celui des « j'aime » avec le document
  `users/{uid}/likes/{post}` du compte, écrit dans la même opération.
- Dossiers KYB (`kyb/{uid}`) : le titulaire soumet son dossier, puis le soumet de nouveau après
  un refus ; seul un administrateur le liste et le tranche. Le dossier peut demander à récupérer une
  fiche existante sans propriétaire (`claimEstablishmentId`, contrôlé à la soumission) ; rien n'est
  rattaché à la demande : à la validation du dossier, le déclencheur `onUpdateKybClaim` pose
  `ownerUid` sur la fiche si elle est toujours libre, et note `claimResult` (`ATTACHED`,
  `ALREADY_OWNED` ou `NOT_FOUND`), que le pro ne peut pas écrire.
- Amitiés et messagerie : une amitié est créée par l'un des deux comptes et acceptée par
  l'autre. Une conversation à deux est créée par l'un de ses participants, sous l'identifiant
  de leur paire ; seuls ses participants la lisent, la modifient et y écrivent, sans en changer
  les membres. Un message garde son expéditeur, son texte et son type.
- Demandes de push (`notifications`) : un client n'en crée que trois types (message, demande
  d'ami, acceptation), à un seul destinataire, adossés à un fait récent qu'il vient d'écrire ;
  aucune lecture.
- Blog (`articles`) : public en lecture, écrit par les administrateurs.

**Storage.** Chaque compte envoie, lit et supprime les images de son dossier `users/{uid}/` et
les médias de ses publications `posts/{uid}/` (images de 15 Mo, vidéos de 100 Mo au plus).
Les images d'une fiche, de ses évènements, promotions et vins sont écrites par son propriétaire
au dossier KYB validé ; un administrateur écrit aussi celles des fiches et des évènements. Les pièces KYB (`kyb/{uid}/identity`, `kbis`,
`license4`, JPEG, PNG ou PDF de 15 Mo au plus) sont envoyées par le titulaire et lues par les
seuls administrateurs. Les médias d'une conversation sont réservés à ses participants. Les
pièces jointes des signalements sont déposées sans remplacement ni suppression possibles. Les
images du blog sont réservées aux administrateurs. Aucune liste de dossier.

**Realtime Database.** Seul `tchat/status/{conversation}/{uid}`, l'état en direct d'un
participant, est accessible aux comptes connectés ; chacun n'écrit que son propre état, dans
une conversation dont l'identifiant contient son uid.

## App Check

App Check permet à Firebase de n'accepter que les requêtes venues des apps et du back-office
d'origine. L'activation côté clients se fait dans les apps (Play Integrity, App Attest) et dans
le back-office (cms/README.md) ; la vérification se règle ici, service par service.

- **Firestore, Storage, Realtime Database** : console Firebase, App Check, onglet API, puis
  application de la vérification pour chaque service. Les Cloud Functions passent par l'Admin
  SDK et ne sont pas concernées.
- **Appelables** : option `enforceAppCheck` des options de `onCall`, dans
  `functions/src/callables/index.ts` (ou pour toutes les appelables à la fois, dans
  `setGlobalOptions`). Sans elle, une appelable accepte les appels avec ou sans jeton, et
  `request.app` indique si un jeton valide accompagnait l'appel.

  ```ts
  export const recordStat = onCall(
    { enforceAppCheck: true },
    limitCallable("recordStat", callableAdapter("callables/stats/record_stat"), { uid: 30, ip: 60 })
  );
  ```

- **Points d'entrée HTTP** : les webhooks Stripe et Mux sont appelés par les serveurs de ces
  services, et les formulaires de la landing par des navigateurs sans App Check : ils restent
  hors de cette vérification.

**Ordre de mise en place.** Activer App Check dans les apps et le back-office, publier ces
versions, suivre dans la console la part de requêtes vérifiées, puis appliquer la vérification.
Une fois celle-ci appliquée, une version des apps sans App Check voit ses requêtes refusées.

## Tests

- **Cloud Functions** : `cd functions && npm test` compile le TypeScript puis lance les tests
  unitaires (`node --test`, fichiers `*.test.ts` à côté du code).
- **Règles** : `rules-tests/` rejoue les règles Firestore, Storage et Realtime Database du dépôt
  dans les émulateurs (`@firebase/rules-unit-testing`, `node --test`), projet `demo-wineshare`,
  sans aucun accès au projet réel. Il faut le CLI Firebase et Java 21 ou plus, en tête du `PATH`
  (le CLI ne lit pas `JAVA_HOME`). Ports :
  Firestore 8080, Storage 9199, Realtime Database 9500. Un fichier par domaine : comptes,
  administrateurs, configuration, publications, notes, évènements, demandes de push,
  messagerie, KYB (Firestore et Storage), Storage, Realtime Database. La variable `RULES_DIR`
  rejoue les tests sur une autre copie des fichiers de règles.

## Site et CMS

Firebase Hosting publie le back-office (`cms/dist`) sur la cible `cms`, rattachée au site
`wineshare-cms` dans `.firebaserc`. Les en-têtes (`firebase.json`) interdisent l'indexation et
l'affichage dans un cadre ; les fichiers compilés sont servis en cache immuable, les pages sans
cache. Fonctionnement, accès et procédure administrateur : `cms/README.md`.

La landing publique est hébergée à part ; elle appelle les trois points d'entrée HTTP de la
landing décrits plus haut.

## Outils

| Script | Rôle |
|---|---|
| `tool/seed/seed.mjs` | Données de maquette (`npm --prefix functions run seed`), voir `tool/seed/README.md` |
| `tool/demo/demo.mjs` | Jeu de démonstration, à blanc par défaut, voir `tool/demo/README.md` |
| `tool/algolia/reindex.mjs` | Reconstruction complète des index Algolia (`npm --prefix functions run algolia:reindex`) |
| `tool/backfill_*.mjs` | Reprises ponctuelles de données (auteurs, pseudos, notes) |
| `tool/check-secrets.sh` | Recherche de clés dans les fichiers suivis |

Ces scripts utilisent les identifiants par défaut de l'application
(`gcloud auth application-default login`).

## Commandes

```bash
# Cloud Functions
cd functions && npm ci
npm test                                  # compilation puis tests unitaires

# Tests des règles (émulateurs Firebase, Java 21 ou plus)
cd rules-tests && npm ci && npm test

# Déploiement des règles et des index (TTL compris)
firebase deploy --only firestore:rules,firestore:indexes,storage,database --project wineshare-448aa

# Déploiement des fonctions, par groupes
npm --prefix functions run build
firebase deploy --only functions:recordStat,functions:leaveEvent --project wineshare-448aa

# Back-office
firebase deploy --only hosting:cms --project wineshare-448aa
```

Les fonctions se déploient par groupes de huit au plus, avec une quinzaine de minutes entre deux
groupes : chaque fonction déployée démarre une instance, et le quota de CPU Cloud Run du projet
dans la région (20 vCPU) est partagé par toutes les instances.

## Abonnement Premium (Stripe)

Le pro s'abonne sur wineshare.fr/abonnement : `createCheckoutSession` ouvre la page de paiement, `createPortalSession`
l'espace client (carte, factures, résiliation), `stripeWebhook` écrit `premium` sur ses fiches. Règles : `functions/src/billing/billing.ts`.

Dans Stripe (d'abord en mode test, puis en mode réel) :

1. Trois prix récurrents HT en euros : Fondateur 29 €/mois, Standard 39 €/mois, annuel 390 €/an.
2. Un taux de taxe de 20 %, **exclusif** (TVA France).
3. Moyens de paiement : carte, Apple Pay et Google Pay seulement.
4. Facturation, relances : relancer pendant 1 semaine puis **annuler l'abonnement** (CGV article 5.3).
5. Portail client : factures, changement de carte, résiliation **en fin de période** ; changement de formule désactivé.
6. Webhook vers l'URL de `stripeWebhook` : `checkout.session.completed`, `customer.subscription.created`,
   `customer.subscription.updated`, `customer.subscription.deleted`, `invoice.paid`, `invoice.payment_failed`.

Côté Firebase : les deux secrets ci-dessus (`firebase functions:secrets:set NOM`), puis dans `functions/.env.wineshare-448aa` :

    STRIPE_PRICE_FOUNDER=price_…
    STRIPE_PRICE_MONTHLY=price_…
    STRIPE_PRICE_ANNUAL=price_…
    STRIPE_TAX_RATE=txr_…
    SITE_URL=https://www.wineshare.fr
