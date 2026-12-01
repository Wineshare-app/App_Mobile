# Jeu de démonstration (La Vigne Bleue)

Prérequis : `npm ci --prefix functions`, identifiants par défaut (`gcloud auth application-default login`) et `GOOGLE_CLOUD_QUOTA_PROJECT=wineshare-448aa`.
- `node tool/demo/demo.mjs` : plan à blanc, n'écrit rien. `--images <dossier>` (photos JPEG nommées comme dans `data.mjs` ; par défaut `tool/demo/images`, les 36 photos versionnées avec l'outil), `--project <id>`.
- `--apply` : crée un compte pro (Hugo Bertrand, fiche « La Vigne Bleue », Paris 3e) et un compte client (Camille Laurent), 4 profils d'appoint sans connexion, carte de 8 vins, 3 évènements, 2 promotions, 10 publications avec commentaires, 3 articles de blog (`articles/demo-article-N`), « j'aime », amitiés, abonnements, 2 conversations, notifications et statistiques de fiche (60 jours). Refuse de tourner si les comptes, la fiche ou l'un des documents à créer (pseudo, code de parrainage…) existent déjà.
- Mots de passe aléatoires dans `<dossier images>/../comptes-demo.json` (mode 600), jamais affichés. Attend ~1 à 3 min les déclencheurs (note de la fiche) avant d'écrire les statistiques.
- Tous les documents portent `demo: true` ; ids préfixés `demo-` ; photos sous `demo/` dans Storage ; sources et licences des photos dans `photos.json`.
- Purge : `--purge` liste, `--purge --apply` supprime tout (documents, les 33 photos du jeu sous `demo/`, sous-collections, nœud temps réel, comptes Auth) puis revérifie après 20 s (« AUCUN RESTE »).
- Les profils clients démo sont indexés dans Algolia (recherche de personnes) tant qu'ils existent.
