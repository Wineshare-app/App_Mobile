"use client";

import { useState } from "react";
import { toast } from "sonner";
import { deleteEstablishment, deletionErrorMessage } from "@/lib/admin_delete";
import { Dialog, DialogActions } from "@/components/ui/Dialog";
import { Button } from "@/components/ui/Button";

/** Confirmation de suppression d'un ou plusieurs établissements, un par un : un refus n'arrête pas les autres. */
export function DeleteEstablishmentsDialog({ ids, open, onClose, onDone }: { ids: string[]; open: boolean; onClose: () => void; onDone: () => void }) {
  const [busy, setBusy] = useState(false);

  const run = async () => {
    setBusy(true);
    const failures: string[] = [];
    let done = 0;
    for (const id of ids) {
      try {
        await deleteEstablishment(id);
        done++;
      } catch (e) {
        failures.push(deletionErrorMessage(e));
      }
    }
    setBusy(false);
    if (done > 0) toast.success(`${done} établissement(s) supprimé(s).`);
    if (failures.length > 0) toast.error([...new Set(failures)].join(" "));
    if (done > 0) onDone();
    onClose();
  };

  return (
    <Dialog open={open} onClose={onClose} busy={busy} title={`Supprimer ${ids.length} établissement(s) ?`}>
      <p className="text-sm text-text-secondary">Cette action est définitive. Les fiches, leurs cartes des vins, avis, évènements, promotions et photos seront supprimés. Les comptes des professionnels sont conservés.</p>
      <DialogActions>
        <Button variant="secondary" disabled={busy} onClick={onClose}>Annuler</Button>
        <Button variant="destructive" loading={busy} onClick={run}>Supprimer</Button>
      </DialogActions>
    </Dialog>
  );
}
