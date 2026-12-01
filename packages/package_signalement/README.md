# Kosmos Signalement Package

Package de gestion des signalements pour les applications Kosmos Digital.

---

## 📋 Description

Ce package permet de :
- Signaler du contenu inapproprié (utilisateurs, messages, commentaires)
- Afficher une page de signalement avec motifs prédéfinis
- Sauvegarder les signalements dans Firestore

---

## ⚙️ Configuration

### Clé de configuration

**Aucune clé de configuration** - Ce package n'utilise pas le système `PackageConfig`.

### Utilisation directe

Le package s'utilise directement via le widget `SignalPage` avec tous les paramètres nécessaires.

---

## 🎨 Thèmes

| Clé de thème | Type | Description |
| --- | --- | --- |
| `"signal_theme"` | `KosmosSignalThemeData` | Thème de la page de signalement |

### Propriétés du thème

```dart
KosmosSignalThemeData(
  pageTitleStyle: TextStyle?,
  sectionTitleStyle: TextStyle?,
  checkboxListTileActiveColor: Color?,
  checkboxListTileTitleStyle: TextStyle?,
  primaryButtonThemeName: String?,
  descriptionThemeFormField: String?,
  appBarColor: Color?,
  backgroundColor: Color?,
  backgroundWidget: Widget?,
)
```

### Enregistrement du thème

```dart
appTheme.addTheme("signal_theme", KosmosSignalThemeData(
  pageTitleStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
  sectionTitleStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
  checkboxListTileActiveColor: Colors.blue,
  backgroundColor: Colors.white,
));
```

---

## 📖 Usage

### Ouvrir la page de signalement

```dart
Navigator.of(context).push(MaterialPageRoute(
  builder: (_) => SignalPage(
    pageTitle: "Signaler cet utilisateur",
    sectionTitle: "Pourquoi signalez-vous cet utilisateur ?",
    reportParent: FirebaseFirestore.instance
        .collection("users")
        .doc(userId),
    reportCollection: FirebaseFirestore.instance
        .collection("reports"),
    onReport: (ctx, ref, reasons, description) async {
      // Logique après signalement réussi
      Navigator.of(ctx).pop();
      ScaffoldMessenger.of(ctx).showSnackBar(
        SnackBar(content: Text("Signalement envoyé")),
      );
    },
    options: [
      SignalOption(
        title: "Contenu inapproprié",
        value: "inappropriate",
      ),
      SignalOption(
        title: "Spam",
        value: "spam",
      ),
      SignalOption(
        title: "Harcèlement",
        value: "harassment",
      ),
      SignalOption(
        title: "Autre",
        value: "other",
        withDescription: true, // Ajoute un champ description
      ),
    ],
  ),
));
```

### Paramètres de SignalPage

| Paramètre | Type | Description |
| --- | --- | --- |
| `pageTitle` | `String?` | Titre de la page |
| `sectionTitle` | `String?` | Titre de la section des options |
| `reportParent` | `DocumentReference` | Document à signaler |
| `reportCollection` | `CollectionReference` | Collection pour stocker les signalements |
| `onReport` | `Function` | Callback après signalement |
| `options` | `List<SignalOption>` | Options de signalement |
| `theme` | `KosmosSignalThemeData?` | Thème personnalisé (prioritaire) |
| `themeName` | `String?` | Nom du thème (défaut: `"signal_theme"`) |

### Structure SignalOption

```dart
SignalOption(
  title: String,           // Texte affiché
  value: String,           // Valeur stockée
  withDescription: bool?,  // Ajoute champ texte si true
)
```

---

## 🔗 Intégration commune

### Depuis le tchat

```dart
// Dans TchatFrontEndConfig.onMessageActionSheetButton
TchatButton(
  icon: Icons.flag,
  title: "Signaler",
  onTap: (ctx, ref, message) {
    Navigator.of(ctx).push(MaterialPageRoute(
      builder: (_) => SignalPage(
        reportParent: message.reference,
        // ...
      ),
    ));
  },
)
```

### Depuis un profil utilisateur

```dart
IconButton(
  icon: Icon(Icons.flag),
  onPressed: () => Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => SignalPage(
        pageTitle: "Signaler ${user.displayName}",
        reportParent: user.reference,
        // ...
      ),
    ),
  ),
)
```

---

## 🌐 Traductions requises

```
package.signal.page-title
package.signal.section-title
package.signal.button-report
package.signal.description-hint
```
