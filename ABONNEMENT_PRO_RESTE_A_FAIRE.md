# Abonnement WineShare Pro : ce qui reste à faire

Le code (app Pro + serveur) est prêt. Il reste la configuration chez Apple, Google, RevenueCat et Firebase.
Recette de référence : `Winafoot_Orga/App_Mobile/PAIEMENTS_REVENUECAT.md`.

## Les valeurs à utiliser

| Formule | Prix | Essai / offre | Produit store | Package RevenueCat |
|---|---|---|---|---|
| Fondateur (50 premiers, jusqu'au 31/12/2026) | 29 € HT / mois (39 € HT ensuite, prix garanti 12 mois payés) | 3 mois offerts | `wineshare_fondateur` | `$rc_custom_founder` |
| Standard mensuel | 39 € HT / mois (46,80 € TTC) | 30 jours d'essai | `wineshare_standard` | `$rc_monthly` |
| Standard annuel | 390 € HT / an (32,50 € HT / mois) | 30 jours d'essai | `wineshare_annual` | `$rc_annual` |

- Entitlement RevenueCat : `premium` (le même pour les 3 formules).
- Bundle ID iOS et applicationId Android : `com.wineshare.pro`.
- Projet Firebase : `wineshare-448aa`, fonctions en `europe-west9`.
- Groupe d'abonnements Apple déjà créé : `Wineshare_Abonnement` (3 abonnements, état « Finaliser avant soumission »).

Le serveur reconnaît la formule Fondateur par le préfixe `wineshare_fondateur` du `product_id`. Il a été
changé dans `server/functions/src/premium/premium.ts` (avant : `wineshare_pro_founder`) pour
correspondre à vos identifiants. Sur Google Play, le `product_id` reçu est `wineshare_fondateur:<base plan>`,
ce qui est couvert aussi.

## Déjà fait dans le code

- Réglages → « Abonnement & Paiement » → « Abonnement » → page `PremiumPage` (3 cartes, restaurer, gérer, mentions légales).
- Client RevenueCat, `logIn(uid)` / `logOut()` suivant le compte Firebase.
- Webhook `revenueCatWebhook`, état écrit sur `users/{uid}/metadata/subscription` et sur la fiche établissement, badge fondateur à vie.
- Textes de la page alignés sur la grille (« Toute l'offre Standard », publications des amateurs, statistiques détaillées).

## À faire

### 1. App Store Connect (les 3 abonnements sont créés, il faut les finaliser)

Pour chacun des 3 abonnements (état « Finaliser avant soumission ») :
- [ ] Prix : 39 € / mois (`wineshare_standard`), 390 € / an (`wineshare_annual`), 29 € / mois (`wineshare_fondateur`). Vérifier les prix par pays.
- [ ] Localisation française : nom d'affichage et description.
- [ ] Offre d'introduction « gratuit » : 1 mois pour `wineshare_standard` et `wineshare_annual`, 3 mois pour `wineshare_fondateur`.
- [ ] Capture d'écran de la page d'abonnement (exigée pour la revue) et notes de revue.
- [ ] Niveaux du groupe : aujourd'hui 1 Fondateur, 2 Standard, 3 Annuel. À vérifier : Apple conseille le niveau le plus haut en premier, et l'annuel est d'ordinaire placé au même niveau que le mensuel ou juste en dessous.
- [ ] Localisation du groupe `Wineshare_Abonnement` (nom affiché).
- [ ] Accords : « Apps payantes » signé, coordonnées bancaires et fiscales renseignées (sans cela, aucun abonnement n'est vendable).
- [ ] Xcode : capability *In-App Purchase* sur la cible Runner (`com.wineshare.pro`).
- [ ] Clé API App Store Connect (*In-App Purchase key*) à charger dans RevenueCat (étape 3).
- [ ] Compte *Sandbox tester* pour les essais.
- [ ] Premier envoi de l'app (TestFlight) et soumission des abonnements avec la version.

### 2. Google Play Console

- [ ] L'AAB `com.wineshare.pro` envoyé au moins une fois en test interne.
- [ ] Créer 3 abonnements avec les mêmes identifiants : `wineshare_fondateur`, `wineshare_standard`, `wineshare_annual`.
- [ ] Un plan de base par abonnement : mensuel (Fondateur 29 €, Standard 39 €), annuel (390 €), renouvellement automatique.
- [ ] Offres d'essai gratuit sur le plan de base : 3 mois (Fondateur), 30 jours (Standard et annuel). Éligibilité : nouveaux abonnés.
- [ ] Prix par pays vérifiés (TVA incluse selon les pays).
- [ ] *License testing* : ajouter les e-mails testeurs.
- [ ] Compte de service Google lié à RevenueCat (JSON, droits « Voir les données financières » et « Gérer les commandes et abonnements »).

### 3. RevenueCat (tableau de bord)

- [ ] Projet WineShare Pro, avec l'app iOS (`com.wineshare.pro`) et l'app Android (`com.wineshare.pro`).
- [ ] Clé App Store Connect et compte de service Google chargés.
- [ ] *Products* : importer les 3 produits des 2 stores.
- [ ] *Entitlement* `premium` : y rattacher les 3 produits.
- [ ] *Offering* **Current** avec exactement 3 packages :
  - `$rc_custom_founder` (identifiant personnalisé) → `wineshare_fondateur`
  - `$rc_monthly` → `wineshare_standard`
  - `$rc_annual` → `wineshare_annual`
- [ ] Récupérer les clés publiques SDK : `appl_…` (iOS), `goog_…` (Android).
- [ ] Facultatif pour les essais en debug : clé du Test Store (préfixe `test_`, ignorée en release).

### 4. Clés dans les builds

Le code lit `RC_API_KEY_ANDROID` et `RC_API_KEY_IOS`. Sans elles, la page affiche « Bientôt disponible ».

```bash
fvm flutter build appbundle --release \
  --dart-define=RC_API_KEY_ANDROID=goog_xxx
fvm flutter build ipa --release \
  --dart-define=RC_API_KEY_IOS=appl_xxx
```

- [ ] Clés ajoutées en local et dans la CI (s'il y en a une).

### 5. Firebase : webhook

```bash
firebase functions:secrets:set REVENUECAT_WEBHOOK_AUTH --project wineshare-448aa   # longue valeur aléatoire
firebase deploy --only functions:revenueCatWebhook --project wineshare-448aa
firebase functions:list --project wineshare-448aa    # pour relever l'URL exacte
```

- [ ] Secret créé.
- [ ] Fonction déployée (le changement de préfixe fondateur est dans ce déploiement).
- [ ] RevenueCat → Integrations → Webhooks : URL de la fonction (de la forme `https://revenuecatwebhook-<id>.europe-west9.run.app` ou `https://europe-west9-wineshare-448aa.cloudfunctions.net/revenueCatWebhook`, selon `functions:list`) et en-tête `Authorization` = la valeur du secret. Le serveur compare l'en-tête telle quelle : si vous mettez `Bearer xxx` dans RevenueCat, le secret doit contenir `Bearer xxx`. Bouton « Send test event » : attendre un 200.
- [ ] Règles Firestore : déjà fermées aux clients pour `users/{uid}/metadata/subscription` et pour `premium` / `premiumUntil` / `founder` des fiches. Les redéployer seulement si `firestore.rules` a changé.

### 6. Tests de bout en bout (sandbox)

- [ ] `app_config/metadata` : ajouter `revenuecat.acceptSandbox: true` (sinon les achats de test et TestFlight sont ignorés).
- [ ] iOS (sandbox / TestFlight) puis Android (testeur de licence) : acheter chacune des 3 formules.
- [ ] Vérifier : client visible dans RevenueCat avec l'uid Firebase, webhook en 200, `premium: true` sur `users/{uid}/metadata/subscription` et sur la fiche, la page passe seule à « Vous êtes abonné ».
- [ ] Fondateur : `founder: true` sur la fiche, badge « Établissement fondateur » visible, et la carte Fondateur disparaît pour ce compte.
- [ ] « Restaurer un abonnement » fonctionne ; « Gérer mon abonnement » ouvre le store.
- [ ] Les limites de l'offre gratuite (événements, promotions, vins) tombent après l'achat.
- [ ] Remettre `revenuecat.acceptSandbox` à `false` avant la mise en production.

### 7. Avant la publication

- [ ] Page d'abonnement conforme Apple : prix et durée visibles, texte de renouvellement automatique (présent), liens CGVU et confidentialité (présents), bouton « Restaurer » (présent).
- [ ] Formule Fondateur : ouverte jusqu'au 31/12/2026 inclus et dans la limite de 50 fiches (`pro/lib/provider/founder_provider.dart`). Retirer le package `$rc_custom_founder` de l'offering après la date si vous voulez aussi la fermer côté store.
- [ ] Nom « Standard » : l'écran garde « Premium » dans le titre, le badge et les Réglages ; seuls les avantages disent « Standard ». À harmoniser si vous voulez un seul nom.

## Pièges connus

- Offering « Current » vide ou clé absente du build : aucune formule affichée.
- Achat sans `logIn(uid)` : le webhook reçoit un ID anonyme et ne met rien à jour (déjà géré par `syncPremiumIdentity`).
- Android : si le produit a plusieurs offres d'essai, RevenueCat choisit l'offre d'introduction la moins chère.
- Ne jamais donner l'accès à l'app juste après l'achat : seul le webhook écrit l'état.

## Vérifications faites et limites

- `premium_plans_test.dart` : passe (12 tests).
- Tests serveur (`premium.test.ts`, `webhook.test.ts`) : mis à jour avec les nouveaux identifiants, **non lancés** (dépendances Node non installées : `npm install` puis `npm test` dans `server/functions`).
- `premium_test.dart` (widget) : mis à jour, **non exécuté**. Il ne compile pas avec le Flutter installé ici (3.47.7), alors que le projet demande 3.41.9 (`pro/.fvmrc`). À lancer avec `fvm flutter test`.
