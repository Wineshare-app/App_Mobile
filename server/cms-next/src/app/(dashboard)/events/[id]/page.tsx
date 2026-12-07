"use client";

import { useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { toast } from "sonner";
import { deleteDoc, doc, updateDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useDocumentData } from "@/lib/firebase/hooks";
import { prepareEventSave } from "@/lib/events_save";
import type { PartnerEvent } from "@/lib/events";
import { EventForm, type EventDraft } from "@/components/events/EventForm";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

export default function EventDetailPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const ref = useMemo(() => doc(db(), "events", id), [id]);
  const { data: event, error: loadError } = useDocumentData<PartnerEvent>(ref);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [deleting, setDeleting] = useState(false);

  if (loadError) return <Alert tone="error">L&apos;évènement n&apos;a pas pu être lu.</Alert>;
  if (event === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (event === null) return <Alert tone="error">Cet évènement n&apos;existe plus.</Alert>;

  const save = async (draft: EventDraft) => {
    setSaving(true);
    setSaveError(null);
    try {
      const fields = await prepareEventSave(draft);
      await updateDoc(ref, fields);
      toast.success("Évènement enregistré.");
    } catch (e) {
      setSaveError(e instanceof Error ? e.message : "L'enregistrement a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  const remove = async () => {
    setDeleting(true);
    try {
      await deleteDoc(ref);
      toast.success("Évènement supprimé.");
      router.push("/events");
    } catch {
      toast.error("La suppression a échoué.");
      setDeleting(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title={event.title || "Évènement"} actions={<Button variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer</Button>} />
      <EventForm initial={event} saving={saving} error={saveError} onSave={save} onCancel={() => router.push("/events")} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={deleting} title="Supprimer cet évènement ?">
        <p className="text-sm text-text-secondary">Cette action est définitive.</p>
        <DialogActions>
          <Button variant="secondary" disabled={deleting} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={deleting} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
