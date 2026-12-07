"use client";

import { useState } from "react";
import { toast } from "sonner";
import { doc, serverTimestamp, updateDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useAuth } from "@/lib/auth/AuthProvider";
import { kybDecision, REJECTION_REASON_MAX } from "@/lib/kyb";
import { Dialog, DialogActions } from "@/components/ui/Dialog";
import { Textarea } from "@/components/ui/Field";
import { Button } from "@/components/ui/Button";

/** Confirmation de la décision du dossier KYB `entityId` : accepter, ou refuser avec un motif obligatoire. */
export function DecisionDialog({ approve, entityId, claims, onClose }: { approve: boolean; entityId: string; claims: boolean; onClose: () => void }) {
  const { user } = useAuth();
  const [reason, setReason] = useState("");
  const [saving, setSaving] = useState(false);
  const decision = kybDecision(approve, reason);

  const confirm = async () => {
    if (decision.error !== null || !decision.update) return;
    const uid = user?.uid;
    if (!uid) {
      toast.error("Session expirée : reconnectez-vous au back-office.");
      return;
    }
    setSaving(true);
    try {
      // Les règles Firestore n'autorisent à un administrateur que ces quatre champs, `reviewedAt` à l'horodatage serveur et `reviewedBy` à son uid.
      await updateDoc(doc(db(), "kyb", entityId), { ...decision.update, reviewedAt: serverTimestamp(), reviewedBy: uid });
      toast.success(approve ? "Dossier accepté." : "Dossier refusé.");
      onClose();
    } catch (error) {
      const code = (error as { code?: string } | null)?.code;
      toast.error(
        code === "permission-denied"
          ? "Décision refusée par les règles Firestore : le dossier a peut-être déjà été traité, ou votre compte n'est plus administrateur."
          : "La décision n'a pas pu être enregistrée. Réessayez.",
      );
    } finally {
      setSaving(false);
    }
  };

  return (
    <Dialog open onClose={onClose} busy={saving} title={approve ? "Accepter ce dossier ?" : "Refuser ce dossier"}>
      <div className="flex flex-col gap-3">
        {approve ? (
          <>
            <p className="text-sm text-text">Le professionnel retrouvera l&apos;accès complet à l&apos;application WineShare Pro.</p>
            {claims && <p className="text-sm text-text">Il a demandé à récupérer une fiche existante : elle lui sera rattachée automatiquement si elle n&apos;a toujours pas de propriétaire.</p>}
          </>
        ) : (
          <>
            <p className="text-sm text-text">Le motif est obligatoire : il sera communiqué au professionnel, qui pourra soumettre à nouveau son dossier.</p>
            <Textarea autoFocus rows={4} value={reason} disabled={saving} error={reason !== "" && decision.error !== null} onChange={(e) => setReason(e.target.value)} />
            <div className="flex justify-between gap-3 text-xs">
              <span className="text-danger">{reason !== "" && decision.error !== null ? decision.error : ""}</span>
              <span className="text-text-secondary">{reason.trim().length} / {REJECTION_REASON_MAX}</span>
            </div>
          </>
        )}
      </div>
      <DialogActions>
        <Button variant="secondary" disabled={saving} onClick={onClose}>Annuler</Button>
        <Button variant={approve ? "primary" : "destructive"} loading={saving} disabled={decision.error !== null} onClick={confirm}>
          {approve ? "Confirmer l'acceptation" : "Confirmer le refus"}
        </Button>
      </DialogActions>
    </Dialog>
  );
}
