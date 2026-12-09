"use client";

import { useMemo, useState } from "react";
import { useRouter } from "next/navigation";
import { toast } from "sonner";
import { doc, serverTimestamp, updateDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { deleteEstablishment, deletionErrorMessage } from "@/lib/admin_delete";
import { useDocumentData } from "@/lib/firebase/hooks";
import { prepareEstablishmentSave, type Establishment } from "@/lib/establishments";
import { EstablishmentForm, type EstablishmentDraft } from "@/components/establishments/EstablishmentForm";
import { WineImportPanel } from "@/components/wine-import/WineImportPanel";
import { ProAccessPanel } from "@/components/pro-access/ProAccessPanel";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

export function EstablishmentDetailPage({ id, basePath, partnerDefault, allowDelete }: { id: string; basePath: string; partnerDefault: boolean; allowDelete: boolean }) {
  const router = useRouter();
  const ref = useMemo(() => doc(db(), "establishments", id), [id]);
  const { data: establishment, error: loadError } = useDocumentData<Establishment>(ref);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [deleting, setDeleting] = useState(false);

  if (loadError) return <Alert tone="error">La fiche n&apos;a pas pu être lue.</Alert>;
  if (establishment === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (establishment === null) return <Alert tone="error">Cette fiche n&apos;existe plus.</Alert>;

  const save = async (draft: EstablishmentDraft) => {
    setSaving(true);
    setSaveError(null);
    try {
      await updateDoc(ref, { ...prepareEstablishmentSave(draft), updatedAt: serverTimestamp() });
      toast.success("Fiche enregistrée.");
    } catch (e) {
      const refused = (e as { code?: string } | null)?.code === "permission-denied";
      setSaveError(refused ? "Enregistrement refusé par les règles Firestore." : "L'enregistrement a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  const remove = async () => {
    setDeleting(true);
    try {
      await deleteEstablishment(id);
      toast.success("Établissement supprimé.");
      router.push(basePath);
    } catch (e) {
      toast.error(deletionErrorMessage(e));
      setDeleting(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader
        title={establishment.name || "Établissement"}
        actions={allowDelete ? <Button variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer</Button> : undefined}
      />
      <EstablishmentForm initial={establishment} partnerDefault={partnerDefault} allowCustomId={false} saving={saving} error={saveError} onSave={save} onCancel={() => router.push(basePath)} />
      <WineImportPanel establishmentId={id} />
      <ProAccessPanel establishmentId={id} hasOwner={Boolean(establishment.ownerUid)} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={deleting} title="Supprimer cet établissement ?">
        <p className="text-sm text-text-secondary">Cette action est définitive. La fiche, sa carte des vins, ses avis, ses évènements, ses promotions et ses photos seront supprimés. Le compte du professionnel, s&apos;il y en a un, est conservé.</p>
        <DialogActions>
          <Button variant="secondary" disabled={deleting} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={deleting} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
