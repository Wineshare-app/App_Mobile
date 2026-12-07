"use client";

import { useState } from "react";
import { checkEvent } from "@/lib/event_denorm";
import { EVENT_CATEGORIES, fromDateTimeInput, toDateTimeInput, type PartnerEvent } from "@/lib/events";
import { Field, Input, Select, Textarea, Checkbox } from "@/components/ui/Field";
import { ImageUploader } from "@/components/ui/ImageUploader";
import { Button } from "@/components/ui/Button";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Alert } from "@/components/ui/Feedback";

export type EventDraft = Partial<PartnerEvent>;

const EMPTY: EventDraft = { title: "", category: "degustation", establishmentId: "", capacity: 20, free: true };

export function EventForm({ initial, saving, error, onSave, onCancel }: { initial?: EventDraft | null; saving: boolean; error: string | null; onSave: (draft: EventDraft) => void; onCancel: () => void }) {
  const [draft, setDraft] = useState<EventDraft>({ ...EMPTY, ...initial });
  const set = <K extends keyof EventDraft>(key: K, value: EventDraft[K]) => setDraft((d) => ({ ...d, [key]: value }));

  const checked = checkEvent(draft);
  const titleOk = Boolean(draft.title?.trim()) && (draft.title?.length ?? 0) <= 120;
  const establishmentOk = Boolean(draft.establishmentId?.trim());
  const capacityOk = Number.isInteger(draft.capacity) && (draft.capacity ?? 0) >= 1;
  const canSave = titleOk && establishmentOk && capacityOk && checked.error === null && !saving;

  return (
    <form onSubmit={(e) => { e.preventDefault(); if (canSave) onSave(draft); }} className="flex flex-col gap-6">
      {error && <Alert tone="error">{error}</Alert>}
      {checked.error && <Alert tone="warning">{checked.error}</Alert>}

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Évènement</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Titre" required error={!titleOk && draft.title ? "120 caractères au plus." : null}>
            <Input value={draft.title ?? ""} maxLength={120} onChange={(e) => set("title", e.target.value)} disabled={saving} />
          </Field>
          <Field label="Catégorie" required>
            <Select value={draft.category ?? "degustation"} onChange={(e) => set("category", e.target.value)} disabled={saving}>
              {EVENT_CATEGORIES.map((c) => <option key={c.id} value={c.id}>{c.label}</option>)}
            </Select>
          </Field>
          <div className="sm:col-span-2">
            <Field label="Description"><Textarea value={draft.description ?? ""} onChange={(e) => set("description", e.target.value)} disabled={saving} /></Field>
          </div>
          <div className="sm:col-span-2">
            <ImageUploader label="Image" value={draft.image} onChange={(url) => set("image", url ?? undefined)} pathPrefix={`events/${draft.establishmentId || "new"}`} />
          </div>
          <Field label="Identifiant de la fiche" required description="Identifiant du document de l'établissement (ex. le-barav). Nom, ville et adresse en sont recopiés à l'enregistrement.">
            <Input value={draft.establishmentId ?? ""} onChange={(e) => set("establishmentId", e.target.value)} disabled={saving} />
          </Field>
          <Field label="Places" required>
            <Input type="number" min={1} step={1} value={draft.capacity ?? ""} onChange={(e) => set("capacity", Number(e.target.value))} disabled={saving} />
          </Field>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Dates</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Début" required>
            <Input type="datetime-local" value={toDateTimeInput(draft.startAt)} onChange={(e) => set("startAt", fromDateTimeInput(e.target.value))} disabled={saving} />
          </Field>
          <Field label="Fin">
            <Input type="datetime-local" value={toDateTimeInput(draft.endAt)} onChange={(e) => set("endAt", fromDateTimeInput(e.target.value))} disabled={saving} />
          </Field>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Tarification</h2></CardHeader>
        <CardBody className="flex flex-col gap-4">
          <Checkbox label="Gratuit" description="Décoché : l'inscription coûte des points VIP." checked={draft.free ?? true} onChange={(e) => set("free", e.target.checked)} disabled={saving} />
          {!draft.free && (
            <Field label="Coût en points VIP">
              <Input type="number" min={0} step={1} value={draft.vipCost ?? ""} onChange={(e) => set("vipCost", Number(e.target.value))} disabled={saving} />
            </Field>
          )}
          <Checkbox label="Payant sur place" description="Coché : l'entrée se règle sur place, en euros." checked={draft.paidOnSite ?? false} onChange={(e) => set("paidOnSite", e.target.checked)} disabled={saving} />
          {draft.paidOnSite && (
            <Field label="Prix sur place (€ TTC)">
              <Input type="number" min={0} step="0.01" value={draft.onSitePrice ?? ""} onChange={(e) => set("onSitePrice", Number(e.target.value))} disabled={saving} />
            </Field>
          )}
          <Field label="Lien de réservation" description="Facultatif : page d'inscription externe, en https://.">
            <Input value={draft.registrationUrl ?? ""} onChange={(e) => set("registrationUrl", e.target.value || null)} disabled={saving} />
          </Field>
        </CardBody>
      </Card>

      <div className="flex justify-end gap-3">
        <Button type="button" variant="secondary" onClick={onCancel} disabled={saving}>Annuler</Button>
        <Button type="submit" loading={saving} disabled={!canSave}>Enregistrer</Button>
      </div>
    </form>
  );
}
