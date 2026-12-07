"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { addDoc, collection, serverTimestamp } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { salonDocument, type Salon } from "@/lib/salons";
import { SalonForm } from "@/components/salons/SalonForm";
import { PageHeader } from "@/components/ui/PageHeader";

export default function NewSalonPage() {
  const router = useRouter();
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const save = async (salon: Salon) => {
    setSaving(true);
    setError(null);
    try {
      const ref = await addDoc(collection(db(), "salons"), { ...salonDocument(salon), createdAt: serverTimestamp(), updatedAt: serverTimestamp() });
      router.push(`/salons/${ref.id}`);
    } catch {
      setError("La création a échoué. Réessayez.");
      setSaving(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title="Nouveau salon" />
      <SalonForm saving={saving} error={error} onSave={save} onCancel={() => router.push("/salons")} />
    </div>
  );
}
