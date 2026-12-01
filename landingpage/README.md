# WineShare — site public

Site public du projet Firebase `wineshare-448aa`, servi par Firebase Hosting (site `wineshare-448aa`) :
présentation de l'app, contact, pré-inscription, demande de suppression de compte et textes légaux.
Le site est statique ; ses formulaires passent par des Cloud Functions du dépôt `server`.

## Contenu

```
public/
  index.html            accueil, liens de téléchargement des apps
  support.html          formulaire de contact
  pre-inscription.html  formulaire de pré-inscription
  delete-account.html   demande de suppression de compte
  confirm-delete.html   confirmation de la suppression, depuis le lien reçu par e-mail
  cgvu.html, confidentiality.html, mention.html   textes légaux
  404.html
  config.js             configuration du site
  assets/               feuilles de style, images, icônes
firebase.json           configuration Hosting et routes vers les Cloud Functions
```

## Configuration

`public/config.js` regroupe les réglages du site :

| Clé | Rôle |
|---|---|
| `appName` | Nom affiché dans les titres de page |
| `googleplayURL`, `appstoreURL` | Liens des boutons de téléchargement ; un bouton sans lien n'est pas affiché |
| `captcha_key` | Clé de site reCAPTCHA des formulaires (publique par nature) |
| `googleCloudUrl`, `deleteAccountURL`, `confirmDeletionAccountUrl` | Points d'entrée des formulaires, en chemins relatifs |

## Formulaires et Cloud Functions

Les formulaires appellent des chemins du site, que `firebase.json` route vers les Cloud Functions du projet
(région `europe-west9`), sans passer par un autre domaine :

| Chemin | Fonction | Rôle |
|---|---|---|
| `/api/contact` | `onSendLandingPageMail` | Envoi du formulaire de contact ou de pré-inscription |
| `/api/delete-account` | `onSendLandingPageMailDeleteAccount` | Demande de suppression : envoie un lien de confirmation par e-mail |
| `/api/confirm-delete` | `deleteAccountByEmail` | Confirmation de la suppression à partir du jeton du lien |

Ces fonctions sont développées et déployées depuis le dépôt `server`. Elles limitent le nombre d'appels par
adresse IP et construisent les liens envoyés par e-mail à partir de la variable `LANDING_URL` de leur
configuration (voir le README du dépôt `server`).

**Suppression de compte.** L'utilisateur saisit son adresse sur `delete-account.html`. Il reçoit un e-mail
contenant un lien vers `confirm-delete.html` avec un jeton à durée limitée. La confirmation envoie ce jeton à
`/api/confirm-delete`, qui supprime le compte associé.

## Déploiement

Ce dépôt ne déploie que Hosting :

```bash
firebase deploy --only hosting --project wineshare-448aa
```

Les scripts externes (axios, reCAPTCHA) sont chargés depuis leur CDN, axios en version exacte.
