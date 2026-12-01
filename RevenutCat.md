# Paiements (abonnements) : la recette Wina, à copier

Stack : **RevenueCat** (`purchases_flutter`) + **Firebase** (Cloud Functions + Firestore).
Principe : l'app achète via RevenueCat, RevenueCat prévient ton serveur par **webhook**, le serveur écrit l'état de l'abonnement dans Firestore, l'app **lit** Firestore pour savoir si l'utilisateur a accès.

```
App Flutter ──achat──▶ App Store / Google Play
     │                        │
     │ Purchases.logIn(uid)   ▼
     │                    RevenueCat ──webhook──▶ Cloud Function
     │                                              │ écrit
     └──── lit users/{uid}.access ◀── Firestore ◀───┘
```

L'app ne décide JAMAIS seule qu'un abonnement est actif : elle lit ce que le serveur a écrit.

---

## Étape 1 — Stores (une fois)

1. **App Store Connect** : créer les abonnements (groupe d'abonnements) avec des identifiants du type `monapp_monthly`, `monapp_annual`. Activer la capability *In-App Purchase* dans Xcode.
2. **Google Play Console** : créer les abonnements (identifiant + plans de base). L'app doit avoir été uploadée au moins une fois en test interne.
3. Dans les deux, garder des **identifiants de produit cohérents** : le serveur les parse avec une regex (voir étape 5).

## Étape 2 — RevenueCat (dashboard)

1. Créer le projet, ajouter l'app iOS et l'app Android (connecter les stores).
2. **Products** : importer les produits des stores.
3. **Entitlement** : en créer un (ex. `pro`) et y rattacher les produits.
4. **Offering** : créer l'offering **Current** avec un *package* par produit. Si l'offering « current » est vide, l'app n'affiche aucune offre.
5. Récupérer les **clés publiques SDK** : `appl_…` (iOS) et `goog_…` (Android).

## Étape 3 — App Flutter

### 3.1 Dépendance

```yaml
# pubspec.yaml
purchases_flutter: ^10.17.0
```

### 3.2 Clés injectées au build (pas dans le code)

```
flutter run --dart-define=RC_IOS_KEY=appl_xxx --dart-define=RC_ANDROID_KEY=goog_xxx
```

En CI : variables du dépôt GitHub `RC_IOS_KEY` / `RC_ANDROID_KEY`, passées en `--dart-define` dans les workflows `ios-release.yml` et `android-release.yml`. **Si tu oublies la clé en prod, l'app ne charge aucune formule.**

### 3.3 Le service d'achat (un seul fichier qui connaît le SDK)

Copier `app/lib/billing/billing_service.dart`. Son interface :

```dart
abstract class BillingService {
  bool get isAvailable;                       // clé présente ?
  Future<void> logIn(String uid);             // lie les achats à l'uid Firebase
  Future<List<PlanOffer>> loadOffers();       // produits + prix du store
  Future<PurchaseResult> purchase(String productId, {...});
  Future<bool> restore();                     // « Restaurer mes achats »
  Future<void> presentCodeRedemption();       // codes promo
}
```

Le cœur, version minimale :

```dart
static const _iosKey = String.fromEnvironment('RC_IOS_KEY');
static const _androidKey = String.fromEnvironment('RC_ANDROID_KEY');

await Purchases.configure(PurchasesConfiguration(key));   // une fois
await Purchases.logIn(firebaseUid);                       // après connexion
final offerings = await Purchases.getOfferings();         // offerings.current.availablePackages
await Purchases.purchase(PurchaseParams.package(package));
await Purchases.restorePurchases();
```

**Règle d'or : `Purchases.logIn(uid)` avec l'uid Firebase.** C'est ce `app_user_id` que le webhook reçoit et qui désigne le document `users/{uid}` à mettre à jour. Dans Wina c'est fait dans `access_guard.dart` dès que l'utilisateur est connecté.

Les prix viennent toujours du store (`product.priceString`), **jamais écrits en dur**.

### 3.4 Providers Riverpod (`billing_providers.dart`)

- `billingServiceProvider` : renvoie le service RevenueCat.
- `offersProvider` : charge et groupe les offres pour l'écran d'abonnement.
- `accessInfoProvider` : stream de `users/{uid}` → `AccessInfo` (champs `access.active`, `access.until`, `subscription.*`).
- `paywallEnforcedProvider` : lit `app_config/config.paywall_enforced` (interrupteur du mur de paiement).

### 3.5 Décider de l'accès (`access_info.dart`)

`AccessInfo.activeAt(now)` = `access.active == true` ET `access.until` dans le futur. Le reste de l'app ne fait que lire ça.

### 3.6 Écran d'abonnement

Liste les `PlanOffer`, bouton « S'abonner » → `purchase()`, bouton « Restaurer » → `restore()`. Gérer 2 cas : achat annulé (`PurchaseResult.cancelled`, pas d'erreur) et `BillingUnavailable` (clés absentes).

## Étape 4 — Webhook RevenueCat → Cloud Function

Fichier : `server/functions/src/https_requests/billing/revenuecat_webhook.ts`.

1. Générer un secret long et le stocker :
   ```
   firebase functions:secrets:set REVENUECAT_WEBHOOK_SECRET --project <ton-projet>
   ```
2. Dans RevenueCat → *Integrations → Webhooks* :
   - URL : `https://<région>-<projet>.cloudfunctions.net/revenuecatWebhook`
   - Authorization header : `Bearer <le secret>`
3. La fonction :
   - refuse tout sauf `POST` ;
   - compare l'en-tête `Authorization` au secret (comparaison à temps constant) → sinon **401** ;
   - lit `event.app_user_id` (= uid Firebase) ; inconnu → répond **200** et ignore (RevenueCat rejoue tout ce qui n'est pas 2xx) ;
   - en **transaction Firestore**, calcule le nouvel état et l'écrit ;
   - panne Firestore → **500** (RevenueCat rejoue ; l'horodatage de l'événement rend le rejeu sans danger).

## Étape 5 — Logique d'abonnement (`billing/subscription.ts`)

Fonction pure `applyEvent(prev, event)` qui transforme un événement en état :

| Événement RevenueCat | Statut résultant |
|---|---|
| `INITIAL_PURCHASE`, `RENEWAL`, `PRODUCT_CHANGE`, `UNCANCELLATION`, `SUBSCRIPTION_EXTENDED` | `active` (ou `trial` si `period_type == TRIAL`) |
| `BILLING_ISSUE` | `grace` (accès jusqu'à la fin du délai de grâce) |
| `CANCELLATION` | reste actif jusqu'à l'échéance, `autoRenew = false` (`refunded` si remboursé par le support) |
| `EXPIRATION` | `expired` |

Deux garde-fous importants :
- **Événement plus ancien que `lastEventMs` → ignoré** (RevenueCat peut désordonner/rejouer).
- **Produit inconnu → ignoré** : `parseProduct(productId)` extrait formule + période avec une regex. Adapter la regex à TES identifiants de produits.

Accès : `computeAccess(sub, now)` = actif si statut ∈ {trial, active, grace} **et** `expiresAtMs > now`.

## Étape 6 — Ce que le serveur écrit dans Firestore

Sur `users/{uid}` :

```
subscription: { productId, period, status, expiresAt, trialEnd, store, lastEventMs, autoRenew, environment }
access:       { active: bool, until: Timestamp }
```

Les règles Firestore interdisent au client d'écrire `subscription` et `access` : **seul le serveur** (Admin SDK) les modifie.

## Étape 7 — Mur de paiement (optionnel mais pratique)

Document `app_config/config` avec `paywall_enforced: true|false`.
- `false` / absent : tout est ouvert (utile pour développer et tester).
- Ordre d'activation en prod : déployer les fonctions → donner l'accès aux comptes existants (script `grant-existing-access`) → déployer les règles → passer `paywall_enforced` à `true`.
- Retour arrière : repasser à `false`.

## Étape 8 — Tester sans payer

- **Android** : Play Console → *License testing* (ajouter les e-mails testeurs) + piste de test interne.
- **iOS** : compte *Sandbox tester* dans App Store Connect, ou TestFlight.
- Le webhook reçoit `environment: SANDBOX` : il faut **l'accepter aussi en production** (sinon TestFlight/testeurs Google ne marchent pas).
- Wina a en plus un faux achat (`TestBillingService` + callable `grantTestSubscription`) pour la bêta tant que les stores ne sont pas prêts. Facultatif.

---

## Check-list rapide pour ton autre projet

- [ ] Produits créés dans App Store Connect et Play Console
- [ ] Projet RevenueCat : apps connectées, produits, entitlement, **offering Current**
- [ ] `purchases_flutter` dans `pubspec.yaml`
- [ ] Clés `RC_IOS_KEY` / `RC_ANDROID_KEY` en `--dart-define` (local + CI)
- [ ] Copier `billing_service.dart`, `plan.dart`, `offers.dart`, `access_info.dart`, `billing_providers.dart`
- [ ] `Purchases.logIn(uid Firebase)` après connexion
- [ ] Secret `REVENUECAT_WEBHOOK_SECRET` + webhook configuré dans RevenueCat (`Bearer …`)
- [ ] Copier `revenuecat_webhook.ts` + `subscription.ts` (adapter la regex produit)
- [ ] Règles Firestore : client en lecture seule sur `subscription` / `access`
- [ ] Bouton « Restaurer mes achats » (obligatoire pour Apple)
- [ ] Test sandbox complet : achat → webhook → `users/{uid}.access.active == true`

## Fichiers à copier depuis ce projet

| Côté | Fichier |
|---|---|
| App | `app/lib/billing/billing_service.dart` |
| App | `app/lib/billing/plan.dart`, `offers.dart`, `access_info.dart` |
| App | `app/lib/providers/billing_providers.dart` |
| App | `app/lib/view/page/abonnement_screen.dart`, `access_guard.dart` |
| Serveur | `server/functions/src/https_requests/billing/revenuecat_webhook.ts` |
| Serveur | `server/functions/src/billing/subscription.ts` (+ `store.ts` pour l'écriture Firestore) |
| Serveur | `server/functions/src/config/secrets.ts` (déclaration du secret) |
| CI | `.github/workflows/ios-release.yml`, `android-release.yml` (les `--dart-define`) |

Pour un démarrage simplifié, ignore au début : codes promo, équipes liées, mails de confirmation, `PRODUCT_CHANGE` différé, `fallback_billing_service.dart`, `test_billing_service.dart`.

---
---

# PARTIE 2 — Version simplifiée, code prêt à copier (Flutter + Firebase)

C'est le strict minimum, tiré du code de Wina sans les options (codes promo, équipes liées, mails, tests simulés). À coller dans ton autre app puis adapter. Hypothèses : Flutter + Riverpod, Firebase Auth + Firestore + Cloud Functions (TypeScript, v2).

## A. Config native

- **iOS** : dans Xcode, *Runner → Signing & Capabilities → + Capability → In-App Purchase*. (Je n'ai pas trouvé de réglage spécifique dans le Podfile de Wina : rien d'autre à toucher.)
- **Android** : rien à faire à la main, le plugin ajoute la permission de facturation. Pas de règle ProGuard spéciale dans Wina non plus. Il faut juste que l'app (AAB) ait été uploadée une fois sur une piste de test (interne) dans la Play Console.
- **CI GitHub** : ajouter les variables du dépôt `RC_IOS_KEY` et `RC_ANDROID_KEY` (Settings → Secrets and variables → Actions → Variables), puis dans les commandes de build :
  ```
  flutter build appbundle --release --dart-define=RC_ANDROID_KEY="${{ vars.RC_ANDROID_KEY }}"
  flutter build ipa --release --dart-define=RC_IOS_KEY="${{ vars.RC_IOS_KEY }}"
  ```

## B. Flutter — `billing_service.dart` (version minimale)

```dart
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';

class BillingUnavailable implements Exception {
  const BillingUnavailable();
}

class BillingService {
  static const _iosKey = String.fromEnvironment('RC_IOS_KEY');
  static const _androidKey = String.fromEnvironment('RC_ANDROID_KEY');

  bool _configured = false;

  String get _key =>
      defaultTargetPlatform == TargetPlatform.iOS ? _iosKey : _androidKey;

  bool get isAvailable => _key.isNotEmpty;

  Future<void> _ensureConfigured() async {
    if (!isAvailable) throw const BillingUnavailable();
    if (_configured) return;
    await Purchases.configure(PurchasesConfiguration(_key));
    _configured = true;
  }

  /// À appeler dès que l'utilisateur est connecté : l'uid Firebase devient l'app_user_id du webhook.
  Future<void> logIn(String uid) async {
    if (!isAvailable) return;
    await _ensureConfigured();
    await Purchases.logIn(uid);
  }

  /// À appeler à la déconnexion, sinon l'achat suivant serait rattaché à l'ancien compte.
  Future<void> logOut() async {
    if (!isAvailable || !_configured) return;
    try {
      await Purchases.logOut();
    } catch (_) {}
  }

  /// Les produits de l'offering « Current » de RevenueCat, avec le prix du store.
  Future<List<Package>> loadPackages() async {
    await _ensureConfigured();
    final offerings = await Purchases.getOfferings();
    return offerings.current?.availablePackages ?? const [];
  }

  /// true = acheté, false = annulé par l'utilisateur. Autre échec : exception.
  Future<bool> purchase(Package package) async {
    await _ensureConfigured();
    try {
      await Purchases.purchase(PurchaseParams.package(package));
      return true;
    } on PlatformException catch (e) {
      if (PurchasesErrorHelper.getErrorCode(e) ==
          PurchasesErrorCode.purchaseCancelledError) {
        return false;
      }
      rethrow;
    }
  }

  /// « Restaurer mes achats » (obligatoire pour Apple). true si un abonnement a été retrouvé.
  Future<bool> restore() async {
    await _ensureConfigured();
    final info = await Purchases.restorePurchases();
    return info.entitlements.active.isNotEmpty;
  }
}
```

## C. Flutter — providers (`billing_providers.dart`)

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

final billingServiceProvider = Provider<BillingService>((ref) => BillingService());

/// Offres à afficher (prix issus du store).
final packagesProvider = FutureProvider<List<Package>>(
  (ref) => ref.watch(billingServiceProvider).loadPackages(),
);

/// true si l'utilisateur connecté a un abonnement actif. Lu dans Firestore, écrit par le serveur seul.
final hasAccessProvider = StreamProvider<bool>((ref) {
  return FirebaseAuth.instance.authStateChanges().asyncExpand((user) {
    if (user == null) return Stream.value(false);
    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .snapshots()
        .map((doc) {
      final access = doc.data()?['access'] as Map<String, dynamic>?;
      final until = access?['until'];
      return access?['active'] == true &&
          until is Timestamp &&
          until.toDate().isAfter(DateTime.now());
    });
  });
});
```

## D. Flutter — rattacher les achats à l'utilisateur

À placer une fois, au niveau racine de l'app (dans Wina c'est `access_guard.dart`). Version la plus simple, dans un widget `ConsumerStatefulWidget` en haut de l'arbre :

```dart
@override
void initState() {
  super.initState();
  FirebaseAuth.instance.authStateChanges().listen((user) {
    final billing = ref.read(billingServiceProvider);
    if (user != null) {
      billing.logIn(user.uid).catchError((_) {}); // une erreur RevenueCat ne doit jamais bloquer l'app
    } else {
      billing.logOut();
    }
  });
}
```

## E. Flutter — écran d'abonnement minimal

```dart
class PaywallScreen extends ConsumerWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = ref.watch(packagesProvider);

    // Quand le webhook a écrit l'accès dans Firestore, on referme l'écran tout seul.
    ref.listen<AsyncValue<bool>>(hasAccessProvider, (_, next) {
      if (next.valueOrNull == true) Navigator.of(context).maybePop();
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Abonnement')),
      body: packages.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(packagesProvider),
            child: const Text('Achats indisponibles. Réessayer'),
          ),
        ),
        data: (list) => ListView(
          children: [
            for (final p in list)
              ListTile(
                title: Text(p.storeProduct.title),
                subtitle: Text(p.storeProduct.priceString), // prix du store, jamais en dur
                onTap: () async {
                  try {
                    await ref.read(billingServiceProvider).purchase(p);
                    // Pas d'accès donné ici : on attend le webhook (quelques secondes).
                  } catch (_) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("L'achat a échoué")),
                    );
                  }
                },
              ),
            TextButton(
              onPressed: () => ref.read(billingServiceProvider).restore(),
              child: const Text('Restaurer mes achats'),
            ),
          ],
        ),
      ),
    );
  }
}
```

Pour bloquer une fonctionnalité : `ref.watch(hasAccessProvider).valueOrNull == true`, sinon `Navigator.push(PaywallScreen)`.

Apple exige aussi, sur cet écran : prix et durée visibles, texte de renouvellement automatique, liens CGU et confidentialité, bouton « Restaurer ».

## F. Firebase — le webhook (`functions/src/revenuecat_webhook.ts`)

```ts
import { createHash, timingSafeEqual } from "node:crypto";
import { defineSecret } from "firebase-functions/params";
import { onRequest } from "firebase-functions/v2/https";
import { getFirestore, Timestamp } from "firebase-admin/firestore";

const WEBHOOK_SECRET = defineSecret("REVENUECAT_WEBHOOK_SECRET");

const HANDLED = new Set([
  "INITIAL_PURCHASE", "RENEWAL", "PRODUCT_CHANGE", "CANCELLATION",
  "UNCANCELLATION", "EXPIRATION", "BILLING_ISSUE", "SUBSCRIPTION_EXTENDED",
]);

function safeEqual(a: string, b: string): boolean {
  return timingSafeEqual(createHash("sha256").update(a).digest(), createHash("sha256").update(b).digest());
}

export const revenuecatWebhook = onRequest(
  { secrets: [WEBHOOK_SECRET], region: "europe-west1" }, // ta région
  async (req, res) => {
    if (req.method !== "POST") { res.status(405).send("Method Not Allowed"); return; }
    if (!safeEqual(req.get("authorization") ?? "", `Bearer ${WEBHOOK_SECRET.value()}`)) {
      res.status(401).send("Unauthorized"); return;
    }
    const e = req.body?.event;
    if (typeof e?.type !== "string" || typeof e?.app_user_id !== "string" || typeof e?.event_timestamp_ms !== "number") {
      res.status(400).send("Bad Request"); return;
    }
    // Événement qui ne nous concerne pas : 200, sinon RevenueCat le rejoue.
    if (!HANDLED.has(e.type)) { res.status(200).send("ignored"); return; }

    try {
      const db = getFirestore();
      const ref = db.collection("users").doc(e.app_user_id); // app_user_id = uid Firebase
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(ref);
        if (!snap.exists) return; // utilisateur inconnu (ex. ID anonyme RevenueCat) : on ignore, avec un 200
        const prev = snap.get("subscription");
        // Événement plus ancien que le dernier traité : RevenueCat peut désordonner/rejouer.
        if (prev && e.event_timestamp_ms < (prev.lastEventMs ?? 0)) return;

        let status: string;
        if (e.type === "EXPIRATION") status = "expired";
        else if (e.type === "CANCELLATION" && e.cancel_reason === "CUSTOMER_SUPPORT") status = "refunded";
        else if (e.type === "BILLING_ISSUE") status = "grace";
        else status = e.period_type === "TRIAL" ? "trial" : "active";

        const graceUntil = e.type === "BILLING_ISSUE" ? e.grace_period_expiration_at_ms : undefined;
        const expiresAtMs: number = graceUntil ?? e.expiration_at_ms ?? prev?.expiresAt?.toMillis() ?? 0;
        const productId = e.type === "PRODUCT_CHANGE" ? e.new_product_id : e.product_id;
        const active = ["trial", "active", "grace"].includes(status) && expiresAtMs > Date.now();

        tx.update(ref, {
          subscription: {
            productId,
            status,
            expiresAt: Timestamp.fromMillis(expiresAtMs),
            store: e.store === "PLAY_STORE" ? "play_store" : "app_store",
            autoRenew: !(e.type === "CANCELLATION" || e.type === "EXPIRATION"),
            environment: e.environment === "SANDBOX" ? "sandbox" : "production",
            lastEventMs: e.event_timestamp_ms,
            updatedAt: Timestamp.now(),
          },
          access: { active, until: Timestamp.fromMillis(expiresAtMs) },
        });
      });
      res.status(200).send("ok");
    } catch (err) {
      console.error("revenuecatWebhook", err);
      res.status(500).send("Internal Server Error"); // RevenueCat rejoue : le contrôle d'horodatage rend le rejeu sans danger
    }
  },
);
```

Puis dans `index.ts` : `export { revenuecatWebhook } from "./revenuecat_webhook";` (et `initializeApp()` appelé une fois).

Si tu n'as qu'un seul produit (pas de formules), tu n'as aucune regex à écrire : `productId` est stocké tel quel.

## G. Firebase — règles Firestore

Le client ne doit **jamais** pouvoir écrire `subscription` ni `access` (sinon n'importe qui se donne un abonnement) :

```
match /users/{uid} {
  allow read: if request.auth != null && request.auth.uid == uid;

  allow create: if request.auth != null && request.auth.uid == uid
    && !request.resource.data.keys().hasAny(['subscription', 'access']);

  allow update: if request.auth != null && request.auth.uid == uid
    && !request.resource.data.diff(resource.data).affectedKeys().hasAny(['subscription', 'access']);
}
```

Pour réserver aussi des données côté serveur (comme Wina avec les matchs), dans les règles de la collection concernée :

```
function hasAccess(uid) {
  let a = get(/databases/$(database)/documents/users/$(uid)).data.get('access', {});
  return a.get('active', false) == true && a.get('until', timestamp.value(0)) > request.time;
}
// ex. allow create: if request.auth.uid == uid && hasAccess(uid);
```

Le serveur (Admin SDK) ignore les règles : le webhook peut donc écrire ces champs.

## H. Déploiement, dans l'ordre

```bash
firebase functions:secrets:set REVENUECAT_WEBHOOK_SECRET --project <ton-projet>   # valeur longue au hasard
firebase deploy --only functions:revenuecatWebhook,firestore:rules --project <ton-projet>
firebase functions:list --project <ton-projet>      # pour récupérer l'URL exacte du webhook
```

Ensuite dans RevenueCat → Integrations → Webhooks : URL de la fonction + « Authorization header value » = `Bearer <le même secret>`. Utilise le bouton d'envoi d'un événement de test : tu dois voir un 200.

## I. Test de bout en bout

1. Build de l'app avec les 2 clés (`--dart-define`), connexion avec un compte de test.
2. Android : e-mail ajouté en *License testing* + app installée depuis la piste de test. iOS : compte Sandbox ou TestFlight.
3. Acheter. L'achat est gratuit en test.
4. Vérifier : RevenueCat → Customers (ton uid Firebase apparaît) → logs du webhook en 200 → Firestore `users/{uid}.access.active == true` → l'écran se referme.
5. Si l'écran affiche « indisponible » : clé absente du build, ou offering « Current » vide dans RevenueCat.
6. Si l'achat marche mais l'accès n'arrive pas : regarder `firebase functions:log` et l'onglet webhook de RevenueCat (401 = secret différent, 200 sans effet = `app_user_id` ne correspond à aucun `users/{uid}`).

## Pièges déjà rencontrés dans Wina

- Oublier la clé RevenueCat dans le build de production : plus aucune offre.
- Ne pas appeler `Purchases.logIn(uid)` : le webhook reçoit un ID anonyme, aucun compte n'est mis à jour.
- Refuser les événements `SANDBOX` en production : TestFlight et les testeurs Google ne marcheraient plus.
- Android : sans précision, RevenueCat choisit tout seul l'offre d'introduction la moins chère. Si tu as des offres d'essai ou promo dans la Play Console, il faut acheter explicitement le plan de base (voir `purchase()` dans `billing_service.dart` de Wina).
- Donner l'accès côté app juste après l'achat : toujours attendre le webhook, c'est la seule source de vérité.
