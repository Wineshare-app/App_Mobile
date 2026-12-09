"use client";

import { useState } from "react";
import { toast } from "sonner";
import { deleteAccount, deletionErrorMessage } from "@/lib/admin_delete";
import { Dialog, DialogActions } from "@/components/ui/Dialog";
import { Button } from "@/components/ui/Button";

/** Confirmation de suppression d'un ou plusieurs comptes. Les comptes sont supprimés un par un : un refus (administrateur, soi-même) n'arrête pas les autres. */
export function DeleteAccountDialog({ uids, open, onClose, onDone }: { uids: string[]; open: boolean; onClose: () => void; onDone: () => void }) {
  const [withEstablishments, setWithEstablishments] = useState(false);
  const [busy, setBusy] = useState(false);

  const run = async () => {
    setBusy(true);
    const failures: string[] = [];
    let done = 0;
    for (const uid of uids) {
      try {
        await deleteAccount(uid, withEstablishments);
        done++;
      } catch (e) {
        failures.push(deletionErrorMessage(e));
      }
    }
    setBusy(false);
    if (done > 0) toast.success(`${done} compte(s) supprimé(s).`);
    if (failures.length > 0) toast.error([...new Set(failures)].join(" "));
    if (done > 0) onDone();
    onClose();
  };

  const many = uids.length > 1;
  return (
    <Dialog open={open} onClose={onClose} busy={busy} title={many ? `Supprimer ${uids.length} comptes ?` : "Supprimer ce compte ?"}>
      <div className="flex flex-col gap-3 text-sm text-text-secondary">
        <p>Cette action est définitive : la connexion, le profil, le dossier KYB et les fichiers du compte sont supprimés, et son abonnement Stripe est résilié. Les publications déjà postées restent visibles.</p>
        <label className="flex items-start gap-2 text-text">
          <input type="checkbox" className="mt-0.5" checked={withEstablishments} disabled={busy} onChange={(e) => setWithEstablishments(e.target.checked)} />
          <span>Supprimer aussi ses établissements (avec évènements, promotions et photos). Sinon les fiches sont conservées, sans propriétaire.</span>
        </label>
      </div>
      <DialogActions>
        <Button variant="secondary" disabled={busy} onClick={onClose}>Annuler</Button>
        <Button variant="destructive" loading={busy} onClick={run}>Supprimer</Button>
      </DialogActions>
    </Dialog>
  );
}
