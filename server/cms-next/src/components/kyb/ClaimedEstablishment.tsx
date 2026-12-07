"use client";

import { useEffect, useState } from "react";
import { doc, getDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { kybClaimResultLabel } from "@/lib/kyb";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Alert } from "@/components/ui/Feedback";

/**
 * Fiche que le professionnel demande à récupérer : son nom, son adresse et son propriétaire actuel, lus avec l'identité de
 * l'administrateur. L'administrateur compare la fiche avec la raison sociale du KBIS avant d'accepter.
 */
export function ClaimedEstablishment({ id, result }: { id: string; result: string | null | undefined }) {
  const [fiche, setFiche] = useState<{ name: string; where: string; owned: boolean } | "missing" | "error" | null>(null);

  useEffect(() => {
    let alive = true;
    setFiche(null);
    getDoc(doc(db(), "establishments", id)).then((snap) => {
      if (!alive) return;
      if (!snap.exists()) return setFiche("missing");
      const d = snap.data();
      const where = [d.address, [d.postalCode, d.city].filter(Boolean).join(" ")].filter((p) => typeof p === "string" && p.trim() !== "").join(", ");
      setFiche({ name: String(d.name ?? id), where, owned: typeof d.ownerUid === "string" && d.ownerUid !== "" });
    }, () => alive && setFiche("error"));
    return () => { alive = false; };
  }, [id]);

  const outcome = kybClaimResultLabel(result);

  return (
    <Card>
      <CardHeader><h2 className="font-display text-base font-bold">Établissement demandé</h2></CardHeader>
      <CardBody className="flex flex-col gap-3">
        {fiche === null ? <p className="text-sm text-text-secondary">Chargement de la fiche…</p>
          : fiche === "error" ? <Alert tone="warning">La fiche demandée n&apos;a pas pu être lue (identifiant {id}).</Alert>
          : fiche === "missing" ? <Alert tone="error">La fiche demandée (identifiant {id}) n&apos;existe plus.</Alert>
          : (
            <div className="rounded-field border border-border p-3">
              <p className="font-medium text-text">{fiche.name}</p>
              {fiche.where && <p className="text-sm text-text-secondary">{fiche.where}</p>}
              <p className="text-xs text-text-muted">Identifiant : {id}</p>
              {fiche.owned && !outcome && <Alert tone="warning">Cette fiche a déjà un propriétaire : elle ne pourra pas être rattachée à ce professionnel.</Alert>}
            </div>
          )}
        {outcome && <Alert tone={result === "ATTACHED" ? "success" : "error"}>{outcome}</Alert>}
      </CardBody>
    </Card>
  );
}
