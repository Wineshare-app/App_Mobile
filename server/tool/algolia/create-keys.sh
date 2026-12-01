#!/bin/bash
# WineShare : crée les deux clés Algolia à partir de la clé Admin de l'application.
#
#  1. clé de RECHERCHE (publique, embarquée dans les apps) : droit « search » seul, limitée aux 3 index,
#     100 résultats par requête, 2000 requêtes par heure et par adresse IP (au-delà, l'app retombe sur la recherche locale).
#  2. clé d'ÉCRITURE (secrète, pour les Cloud Functions) : droits « addObject » + « deleteObject » seuls, limitée aux 3 index.
#     Posée DIRECTEMENT dans le secret Firebase ALGOLIA_ADMIN_KEY (entrée standard) : elle n'est jamais affichée.
#     Elle ne peut ni changer les réglages, ni supprimer un index, ni lire les clés : c'est tout ce que les déclencheurs appellent.
#
# La clé Admin est saisie masquée, jamais affichée ni écrite sur disque, ni visible dans la liste des processus.
# Le script de réindexation (npm run algolia:reindex) garde besoin de la clé Admin : ALGOLIA_ADMIN_KEY=… devant la commande.
#
# Usage, dans un terminal : bash <ce fichier>
set -euo pipefail

APP="OSJY4SX68Q"
PROJECT="wineshare-448aa"
INDEXES='["wineshare_establishments","wineshare_wines","wineshare_users"]'

SEARCH_BODY='{"acl":["search"],"indexes":'"$INDEXES"',"description":"WineShare apps - recherche seule","maxHitsPerQuery":100,"maxQueriesPerIPPerHour":2000}'
WRITE_BODY='{"acl":["addObject","deleteObject"],"indexes":'"$INDEXES"',"description":"WineShare fonctions - ecriture des index"}'

read -rsp "Clé Admin Algolia de l'application $APP (saisie masquée) : " ADMIN
echo
[ -n "$ADMIN" ] || { echo "Clé vide, abandon." >&2; exit 1; }

# La clé Admin passe par un fichier de configuration anonyme de curl, pas par la ligne de commande.
create_key() {
  curl -sS --fail-with-body --config <(printf 'header = "X-Algolia-API-Key: %s"\n' "$ADMIN") \
    -H "X-Algolia-Application-Id: $APP" -H "Content-Type: application/json" \
    -X POST "https://$APP.algolia.net/1/keys" -d "$1" \
    | python3 -c 'import json, sys; print(json.load(sys.stdin)["key"])'
}

echo "Création de la clé de recherche…"
SEARCH_KEY="$(create_key "$SEARCH_BODY")"

echo "Création de la clé d'écriture et dépôt dans le secret Firebase ALGOLIA_ADMIN_KEY…"
WRITE_KEY="$(create_key "$WRITE_BODY")"
printf %s "$WRITE_KEY" | firebase functions:secrets:set ALGOLIA_ADMIN_KEY --project "$PROJECT" --data-file -
unset ADMIN WRITE_KEY

echo
echo "Terminé."
echo "Clé de RECHERCHE (publique, à donner à l'assistant) : $SEARCH_KEY"
