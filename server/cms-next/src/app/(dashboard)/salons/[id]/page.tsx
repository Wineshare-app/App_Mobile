"use client";

import { useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { toast } from "sonner";
import { deleteDoc, doc, serverTimestamp, updateDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useDocumentData } from "@/lib/firebase/hooks";
import { salonDocument, type Salon } from "@/lib/salons";
import { SalonForm } from "@/components/salons/SalonForm";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

export default function SalonDetailPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const ref = useMemo(() => doc(db(), "salons", id), [id]);
  const { data: salon, error: loadError } = useDocumentData<Salon>(ref);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [deleting, setDeleting] = useState(false);

  if (loadError) return <Alert tone="error">Le salon n&apos;a pas pu être lu.</Alert>;
  if (salon === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (salon === null) return <Alert tone="error">Ce salon n&apos;existe plus.</Alert>;

  const save = async (draft: Salon) => {
    setSaving(true);
    setSaveError(null);
    try {
      await updateDoc(ref, { ...salonDocument(draft), updatedAt: serverTimestamp() });
      toast.success("Salon enregistré.");
    } catch {
      setSaveError("L'enregistrement a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  const remove = async () => {
    setDeleting(true);
    try {
      await deleteDoc(ref);
      toast.success("Salon supprimé.");
      router.push("/salons");
    } catch {
      toast.error("La suppression a échoué.");
      setDeleting(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title={salon.name || "Salon"} actions={<Button variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer</Button>} />
      <SalonForm initial={salon} saving={saving} error={saveError} onSave={save} onCancel={() => router.push("/salons")} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={deleting} title="Supprimer ce salon ?">
        <p className="text-sm text-text-secondary">Cette action est définitive. Les publications qui l&apos;identifient restent en ligne.</p>
        <DialogActions>
          <Button variant="secondary" disabled={deleting} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={deleting} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
