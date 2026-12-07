"use client";

import { useState } from "react";
import { salonError, type Salon } from "@/lib/salons";
import { fromDateTimeInput, toDateTimeInput } from "@/lib/events";
import { Field, Input, Textarea, Checkbox } from "@/components/ui/Field";
import { ImageUploader } from "@/components/ui/ImageUploader";
import { Button } from "@/components/ui/Button";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Alert } from "@/components/ui/Feedback";

export function SalonForm({ initial, saving, error, onSave, onCancel }: { initial?: Salon | null; saving: boolean; error: string | null; onSave: (salon: Salon) => void; onCancel: () => void }) {
  const [draft, setDraft] = useState<Salon>({ name: "", visible: false, ...initial });
  const [lat, setLat] = useState(initial?.location?.lat?.toString() ?? "");
  const [lng, setLng] = useState(initial?.location?.lng?.toString() ?? "");
  const set = <K extends keyof Salon>(key: K, value: Salon[K]) => setDraft((d) => ({ ...d, [key]: value }));

  const salon: Salon = { ...draft, location: lat.trim() && lng.trim() ? { lat: Number(lat), lng: Number(lng) } : undefined };
  const invalid = salonError(salon);

  return (
    <form onSubmit={(e) => { e.preventDefault(); if (!invalid && !saving) onSave(salon); }} className="flex flex-col gap-6">
      {error && <Alert tone="error">{error}</Alert>}
      {invalid && <Alert tone="warning">{invalid}</Alert>}

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Salon</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <div className="sm:col-span-2">
            <Field label="Nom" required><Input value={draft.name} maxLength={120} onChange={(e) => set("name", e.target.value)} disabled={saving} /></Field>
          </div>
          <div className="sm:col-span-2">
            <Field label="Description"><Textarea value={draft.description ?? ""} onChange={(e) => set("description", e.target.value)} disabled={saving} /></Field>
          </div>
          <div className="sm:col-span-2">
            <ImageUploader label="Photo" value={draft.image} onChange={(url) => set("image", url)} pathPrefix="salons" />
          </div>
          <Checkbox label="Publié" description="Décoché : le salon reste invisible dans l'app." checked={draft.visible ?? false} onChange={(e) => set("visible", e.target.checked)} disabled={saving} />
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Lieu</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Adresse"><Input value={draft.address ?? ""} onChange={(e) => set("address", e.target.value)} disabled={saving} /></Field>
          <Field label="Ville"><Input value={draft.city ?? ""} onChange={(e) => set("city", e.target.value)} disabled={saving} /></Field>
          <Field label="Latitude" required description="Dans Google Maps : clic droit sur le lieu pour copier les deux nombres.">
            <Input type="number" step="any" value={lat} onChange={(e) => setLat(e.target.value)} disabled={saving} />
          </Field>
          <Field label="Longitude" required><Input type="number" step="any" value={lng} onChange={(e) => setLng(e.target.value)} disabled={saving} /></Field>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Dates et entrée</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Début" required><Input type="datetime-local" value={toDateTimeInput(draft.startAt)} onChange={(e) => set("startAt", fromDateTimeInput(e.target.value))} disabled={saving} /></Field>
          <Field label="Fin" required><Input type="datetime-local" value={toDateTimeInput(draft.endAt)} onChange={(e) => set("endAt", fromDateTimeInput(e.target.value))} disabled={saving} /></Field>
          <Field label="Horaires" description="Texte libre, ex. « Sam. 10h-19h, dim. 10h-17h »."><Input value={draft.hours ?? ""} onChange={(e) => set("hours", e.target.value)} disabled={saving} /></Field>
          <Field label="Prix d'entrée (€)" description="0 = gratuit, vide = non affiché."><Input type="number" min={0} step="0.01" value={draft.price ?? ""} onChange={(e) => set("price", e.target.value === "" ? null : Number(e.target.value))} disabled={saving} /></Field>
          <div className="sm:col-span-2">
            <Field label="Lien billetterie" description="Facultatif, en https://."><Input value={draft.ticketUrl ?? ""} onChange={(e) => set("ticketUrl", e.target.value || null)} disabled={saving} /></Field>
          </div>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Exposants</h2></CardHeader>
        <CardBody>
          <Field label="Un exposant par ligne"><Textarea rows={8} value={(draft.exhibitors ?? []).join("\n")} onChange={(e) => set("exhibitors", e.target.value.split("\n"))} disabled={saving} /></Field>
        </CardBody>
      </Card>

      <div className="flex justify-end gap-3">
        <Button type="button" variant="secondary" onClick={onCancel} disabled={saving}>Annuler</Button>
        <Button type="submit" loading={saving} disabled={Boolean(invalid)}>Enregistrer</Button>
      </div>
    </form>
  );
}
