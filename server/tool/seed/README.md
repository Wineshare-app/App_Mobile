# Seed Firestore (maquette)

Prérequis : `npm ci --prefix functions` puis `gcloud auth application-default login` (Application Default Credentials, aucune clé de service).
Exécution : `npm --prefix functions run seed` (upsert `establishments`, `wines`, `events`, `promotions`, `articles`, `posts` (26, dont 6 manuels + 20 paginés, 2 vidéos — URLs mp4 publiques de démo : test-videos.co.uk / download.blender.org, `gtv-videos-bucket` renvoie 403 depuis 2026-09) et `posts/{id}/commentary` (4 sur `p-anna-barav`, dont 1 réponse `metadata.replyTo`), ids stables via `--project wineshare-448aa`).
Idempotent : `set(..., { merge: true })` — relancer le script ne duplique rien et met juste à jour `updatedAt`/`seed: true`.
`establishments/{id}/wineList/{wineId}` (carte des vins pro §2.3, une entrée par vin × établissement, `rank` = ordre de `wines` dans `data.mjs`) est aussi seedée depuis `wines`.
`users` (3 profils `seed-anna|david|margot`, brique 3) et leurs arêtes follow croisées (`users/{uid}/following|followers`) sont aussi seedés. `postCount`/`wineCount` sont recalculés depuis `posts` avant écriture (assert si le `postCount` codé en dur dans `data.mjs` diverge). Le trigger `onCreateUser` envoie un mail vers `*.invalid` (inoffensif). Adresses e-mail inoffensives en seed.
Index composite `posts(authorId asc, status asc, createdAt desc)` déclaré dans `firestore.indexes.json` (racine du repo) ; déployer avec `firebase deploy --only firestore:indexes --project wineshare-448aa`.
