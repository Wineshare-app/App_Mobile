#!/bin/bash
# Cherche une clé ou un jeton laissé dans les fichiers SUIVIS par git (pas dans l'historique). Sortie 1 s'il en trouve.
# Les valeurs ne sont pas affichées : fichier et ligne seulement.
#   bash tool/check-secrets.sh
# Motifs : SendGrid, Stripe, MailerSend, RevenueCat (clés secrètes), jetons GitLab et GitHub, clés privées PEM.
# Les clés Firebase et Google Maps (AIza…) sont publiques par nature et n'en font pas partie.
cd "$(dirname "$0")/.." || exit 2
found=$(git grep -n -I -E \
  'SG\.[A-Za-z0-9_-]{16,}\.[A-Za-z0-9_-]{16,}|(sk|rk)_(live|test)_[A-Za-z0-9]{16,}|whsec_[A-Za-z0-9]{16,}|mlsn\.[a-f0-9]{32,}|sk_[A-Za-z0-9]{24,}|glpat-[A-Za-z0-9_-]{16,}|gh[pousr]_[A-Za-z0-9]{30,}|-----BEGIN [A-Z ]*PRIVATE KEY' \
  -- . ':!*package-lock.json' ':!tool/check-secrets.sh' | cut -d: -f1,2)
[ -z "$found" ] && { echo "Aucun secret trouvé dans les fichiers suivis."; exit 0; }
echo "Secret possible (fichier:ligne) :"; echo "$found"; exit 1
