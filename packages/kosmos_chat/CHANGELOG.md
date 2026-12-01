## 2.1.0 — Restricted Access (2026-04-23)

### Nouvelle fonctionnalité : accès restreint jusqu'à acceptation

Permet de restreindre un tchat one-to-one jusqu'à ce que le destinataire accepte
explicitement la demande de contact. Activé par champ Firestore + flag de config.

---

### Activation

```dart
TchatFrontEndConfig(
  message: TchatMessageViewConfig(
    restrictedStateConfig: TchatRestrictedStateConfig(
      enableRestrictedAccess: true, // désactivé par défaut
    ),
  ),
)
```

Côté Firestore, créer le tchat avec `restrictTchatUntilAccepted: true` :

```dart
await FirebaseFirestore.instance.collection("tchat").doc(tchatId).set({
  ...tchatData,
  "restrictTchatUntilAccepted": true,
});
```

---

### Champs Firestore utilisés

| Champ | Type | Rôle |
|---|---|---|
| `restrictTchatUntilAccepted` | `bool` | Active le mode restreint |
| `restrictedAccessRequesterId` | `String?` | UID du demandeur |
| `restrictedAccessPendingForUserId` | `String?` | UID du receveur en attente |
| `restrictedAccessRefusedRequesterId` | `String?` | UID du demandeur refusé |

---

### États de l'overlay

| État | Qui le voit | Description |
|---|---|---|
| `notSent` | Demandeur | Aucune demande envoyée — bouton "Envoyer une demande" |
| `requester` | Demandeur | Demande envoyée, en attente — lien "Annuler ma demande" |
| `receiver` | Receveur | Demande reçue — boutons "Accepter" / "Refuser" |
| `refused` | Demandeur | Demande refusée — message informatif, aucun renvoi possible |
| `receiverAfterRefusal` | Receveur | A refusé — bouton "Annuler le refus" (repasse en `notSent`) |

---

### Traductions requises

```json
{
  "package": {
    "tchat": {
      "restricted": {
        "not-sent": {
          "title-prefix": "Envoyez une",
          "title-accent": "demande de contact",
          "subtitle": "Pour démarrer une conversation, envoyez d'abord une demande à cet utilisateur.",
          "send": "Envoyer une demande"
        },
        "receiver": {
          "title-prefix": "Souhaite vous",
          "title-accent": "envoyer un message",
          "subtitle": "Acceptez cette demande pour démarrer la conversation.",
          "accept": "Accepter",
          "refuse": "Refuser"
        },
        "requester": {
          "title-prefix": "Demande",
          "title-accent": "envoyée",
          "subtitle": "En attente de l'acceptation de l'autre utilisateur.",
          "cancel": "Annuler ma demande"
        },
        "refused": {
          "title-prefix": "Demande",
          "title-accent": "refusée",
          "subtitle": "Cet utilisateur a refusé votre demande de contact."
        },
        "receiver-after-refusal": {
          "title-prefix": "Vous avez",
          "title-accent": "refusé la demande",
          "subtitle": "Vous avez refusé la demande de contact de cet utilisateur.",
          "undo": "Annuler le refus"
        }
      }
    }
  }
}
```

---

### Overrides optionnels

Toutes les actions et tous les builders peuvent être remplacés :

```dart
TchatRestrictedStateConfig(
  enableRestrictedAccess: true,

  // Remplacer une action (reçoit context + ref + tchat)
  onSendRequest: (context, ref, tchat) async { ... },
  onAcceptRequest: (context, ref, tchat) async { ... },
  onRefuseRequest: (context, ref, tchat) async { ... },
  onCancelRequest: (context, ref, tchat) async { ... },
  onUndoRefuse: (context, ref, tchat) async { ... },

  // Remplacer un écran entier (prioritaire sur title/subtitle builders)
  // Signature : Widget Function(BuildContext, WidgetRef, TchatModel, [FutureOr<void> Function()?])
  notSentInfoBuilder: (ctx, ref, tchat, _) => MyNotSentScreen(tchat: tchat),
  receiverInfoBuilder: (ctx, ref, tchat, onAccept) => MyReceiverScreen(onAccept: onAccept),
  requesterInfoBuilder: (ctx, ref, tchat, _) => MyRequesterScreen(tchat: tchat),
  refusedInfoBuilder: (ctx, ref, tchat, _) => MyRefusedScreen(tchat: tchat),
  receiverAfterRefusalInfoBuilder: (ctx, ref, tchat, _) => MyUndoScreen(tchat: tchat),

  // Remplacer uniquement le titre d'un état
  // Signature : Widget Function(BuildContext, WidgetRef, TchatModel)
  receiverTitleBuilder: (ctx, ref, tchat) => Text("Quelqu'un veut vous parler"),
  notSentTitleBuilder: (ctx, ref, tchat) => MyCustomTitle(),
  requesterTitleBuilder: (ctx, ref, tchat) => MyCustomTitle(),
  refusedTitleBuilder: (ctx, ref, tchat) => MyCustomTitle(),
  receiverAfterRefusalTitleBuilder: (ctx, ref, tchat) => MyCustomTitle(),

  // Remplacer uniquement le sous-titre d'un état
  // Signature : Widget Function(BuildContext, WidgetRef, TchatModel)
  receiverSubtitleBuilder: (ctx, ref, tchat) => MyCustomSubtitle(tchat: tchat),
  notSentSubtitleBuilder: (ctx, ref, tchat) => MyCustomSubtitle(tchat: tchat),
  requesterSubtitleBuilder: (ctx, ref, tchat) => MyCustomSubtitle(tchat: tchat),
  refusedSubtitleBuilder: (ctx, ref, tchat) => MyCustomSubtitle(tchat: tchat),
  receiverAfterRefusalSubtitleBuilder: (ctx, ref, tchat) => MyCustomSubtitle(tchat: tchat),
)
```

---

### Couleurs par défaut

| Mode | Couleur accent |
|---|---|
| Light | `#1B3A6B` (dark navy) |
| Dark | `#5B8FD4` (cornflower blue) |

---

## 0.0.1

* Version initiale.
