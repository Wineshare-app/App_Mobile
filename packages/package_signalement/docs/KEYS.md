# package_signalement - Clés Config & Theme

Package: **package_signalement** (v2.0.0)

---

## Config Keys

Ce package ne définit pas de PackageConfig.

---

## Theme Keys

| Clé | Type | Usage |
|-----|------|-------|
| `SignalementThemeKeys.main` | `KosmosSignalThemeData` | Page de signalement |

### Valeur canonique

```dart
class SignalementThemeKeys {
  static const main = "signal_theme";
}
```

---

## Integration in App

```dart
// Pas de config à enregistrer

// Thème uniquement
appTheme.addTheme(SignalementThemeKeys.main, KosmosSignalThemeData(...));
```
