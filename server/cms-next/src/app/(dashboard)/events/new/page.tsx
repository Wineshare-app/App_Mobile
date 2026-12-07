"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { addDoc, collection, serverTimestamp } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { prepareEventSave } from "@/lib/events_save";
import { EventForm, type EventDraft } from "@/components/events/EventForm";
import { PageHeader } from "@/components/ui/PageHeader";

export default function NewEventPage() {
  const router = useRouter();
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const save = async (draft: EventDraft) => {
    setSaving(true);
    setError(null);
    try {
      const fields = await prepareEventSave(draft);
      const ref = await addDoc(collection(db(), "events"), { ...fields, createdAt: serverTimestamp() });
      router.push(`/events/${ref.id}`);
    } catch (e) {
      setError(e instanceof Error ? e.message : "La création a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title="Nouvel évènement" />
      <EventForm saving={saving} error={error} onSave={save} onCancel={() => router.push("/events")} />
    </div>
  );
}
