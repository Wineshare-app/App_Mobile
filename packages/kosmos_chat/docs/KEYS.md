# kosmos_chat - Clés Config & Theme

Package: **kosmos_chat**

---

## Config Keys

| Clé | Type | Description |
|-----|------|-------------|
| `TchatFrontEndConfig.key` | `TchatFrontEndConfig` | Configuration interface tchat |
| `TchatBackEndConfig.key` | `TchatBackEndConfig` | Configuration backend tchat |
| `TchatGroupSettingsConfig.key` | `TchatGroupSettingsConfig` | Configuration groupes |

### Valeurs canoniques

```dart
TchatFrontEndConfig.key     = "tchat_frontend"
TchatBackEndConfig.key      = "tchat_backend"
TchatGroupSettingsConfig.key = "tchat_group_settings"
```

---

## Theme Keys

| Clé | Type | Usage |
|-----|------|-------|
| `TchatThemeKeys.main` | `TchatThemeData` | Interface tchat |

### Valeur canonique

```dart
class TchatThemeKeys {
  static const main = "tchat_theme";
}
```

---

## Integration in App

### 1. Enregistrer les configs

```dart
packages: {
  TchatFrontEndConfig.key: TchatFrontEndConfig(
    message: TchatMessageViewConfig(
      gifConfig: TchatGifConfig(enableGifs: true, giphyApiKey: "..."),
      reactionConfig: TchatReactionConfig(enableReactions: true),
    ),
  ),
  TchatBackEndConfig.key: TchatBackEndConfig(),
}
```

### 2. Enregistrer le thème

```dart
appTheme.addTheme(TchatThemeKeys.main, TchatThemeData(...));
```

---

## Examples

### Récupérer TchatFrontEndConfig

```dart
TchatFrontEndConfig getTchatFrontEndConfig() {
  final config = getAppModel().dependencies.packages[TchatFrontEndConfig.key];
  assert(config == null || config is TchatFrontEndConfig, 'Type mismatch');
  return (config as TchatFrontEndConfig?) ?? TchatFrontEndConfig();
}
```
