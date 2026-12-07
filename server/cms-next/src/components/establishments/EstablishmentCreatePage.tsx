"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { doc, setDoc, serverTimestamp, collection } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { prepareEstablishmentSave } from "@/lib/establishments";
import { EstablishmentForm, type EstablishmentDraft } from "@/components/establishments/EstablishmentForm";
import { PageHeader } from "@/components/ui/PageHeader";

export function EstablishmentCreatePage({ basePath }: { basePath: string }) {
  const router = useRouter();
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const save = async (draft: EstablishmentDraft) => {
    setSaving(true);
    setError(null);
    try {
      const { customId, ...values } = draft;
      const ref = customId?.trim() ? doc(db(), "establishments", customId.trim()) : doc(collection(db(), "establishments"));
      await setDoc(ref, { ...prepareEstablishmentSave(values), createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
      router.push(`${basePath}/${ref.id}`);
    } catch (e) {
      const refused = (e as { code?: string } | null)?.code === "permission-denied";
      setError(refused ? "Création refusée par les règles Firestore." : "La création a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title="Nouvel établissement" />
      <EstablishmentForm partnerDefault={basePath.endsWith("partner")} allowCustomId saving={saving} error={error} onSave={save} onCancel={() => router.push(basePath)} />
    </div>
  );
}
