"use client";

import { useState } from "react";
import { ESTABLISHMENT_TAGS, MAX_ESTABLISHMENT_TAGS } from "@/lib/constants";
import { ESTABLISHMENT_TYPES, type Establishment } from "@/lib/establishments";
import { Field, Input, Select, Textarea, Checkbox } from "@/components/ui/Field";
import { TagPicker } from "@/components/ui/TagPicker";
import { ImageUploader } from "@/components/ui/ImageUploader";
import { PhotoGallery } from "@/components/ui/PhotoGallery";
import { Button } from "@/components/ui/Button";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Alert } from "@/components/ui/Feedback";

export type EstablishmentDraft = Establishment & { customId?: string };

const EMPTY: EstablishmentDraft = { name: "", country: "France", images: [], tags: [] };

/**
 * Formulaire commun aux trois vues (partenaires / Premium / toutes) : les champs sont identiques, seuls `partnerDefault`
 * (valeur proposée à la création) et les droits de création/suppression changent d'une vue à l'autre.
 */
export function EstablishmentForm({
  initial,
  partnerDefault,
  allowCustomId,
  saving,
  error,
  onSave,
  onCancel,
}: {
  initial?: Partial<Establishment> | null;
  partnerDefault: boolean;
  allowCustomId: boolean;
  saving: boolean;
  error: string | null;
  onSave: (draft: EstablishmentDraft) => void;
  onCancel: () => void;
}) {
  const [draft, setDraft] = useState<EstablishmentDraft>({ ...EMPTY, partner: partnerDefault, ...initial });
  const set = <K extends keyof EstablishmentDraft>(key: K, value: EstablishmentDraft[K]) => setDraft((d) => ({ ...d, [key]: value }));

  const lat = draft.location?.lat;
  const lng = draft.location?.lng;
  const nameOk = draft.name.trim() !== "" && draft.name.length <= 100;
  const locationOk = typeof lat === "number" && lat >= -90 && lat <= 90 && typeof lng === "number" && lng >= -180 && lng <= 180;
  const canSave = nameOk && locationOk && !saving;

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        if (canSave) onSave(draft);
      }}
      className="flex flex-col gap-6"
    >
      {error && <Alert tone="error">{error}</Alert>}

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Identité</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Nom" required error={!nameOk && draft.name !== "" ? "100 caractères au plus." : null}>
            <Input value={draft.name} maxLength={100} onChange={(e) => set("name", e.target.value)} disabled={saving} />
          </Field>
          <Field label="Type">
            <Select value={draft.type ?? ""} onChange={(e) => set("type", e.target.value || undefined)} disabled={saving}>
              <option value="">—</option>
              {ESTABLISHMENT_TYPES.map((t) => <option key={t.id} value={t.id}>{t.label}</option>)}
            </Select>
          </Field>
          <div className="sm:col-span-2">
            <Field label="Description">
              <Textarea value={draft.description ?? ""} onChange={(e) => set("description", e.target.value)} disabled={saving} />
            </Field>
          </div>
          <div className="sm:col-span-2">
            <Field label="Tags" error={null}>
              <TagPicker options={ESTABLISHMENT_TAGS} value={draft.tags ?? []} onChange={(tags) => set("tags", tags)} max={MAX_ESTABLISHMENT_TAGS} />
            </Field>
          </div>
          {allowCustomId && (
            <Field label="Identifiant (facultatif)">
              <Input value={draft.customId ?? ""} placeholder="laisser vide pour un identifiant automatique" onChange={(e) => set("customId", e.target.value)} disabled={saving} />
            </Field>
          )}
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Adresse</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Adresse"><Input value={draft.address ?? ""} onChange={(e) => set("address", e.target.value)} disabled={saving} /></Field>
          <Field label="Code postal"><Input value={draft.postalCode ?? ""} onChange={(e) => set("postalCode", e.target.value)} disabled={saving} /></Field>
          <Field label="Ville"><Input value={draft.city ?? ""} onChange={(e) => set("city", e.target.value)} disabled={saving} /></Field>
          <Field label="Région"><Input value={draft.region ?? ""} onChange={(e) => set("region", e.target.value)} disabled={saving} /></Field>
          <Field label="Département"><Input value={draft.department ?? ""} onChange={(e) => set("department", e.target.value)} disabled={saving} /></Field>
          <Field label="Pays"><Input value={draft.country ?? ""} onChange={(e) => set("country", e.target.value)} disabled={saving} /></Field>
          <Field label="Latitude" required error={lat !== undefined && !locationOk ? "Entre -90 et 90." : null}>
            <Input type="number" step="any" value={lat ?? ""} onChange={(e) => set("location", { lat: Number(e.target.value), lng: lng ?? 0 })} disabled={saving} />
          </Field>
          <Field label="Longitude" required error={lng !== undefined && !locationOk ? "Entre -180 et 180." : null}>
            <Input type="number" step="any" value={lng ?? ""} onChange={(e) => set("location", { lat: lat ?? 0, lng: Number(e.target.value) })} disabled={saving} />
          </Field>
          <Field label="Ouvert jusqu'à"><Input placeholder="ex. 22h" value={draft.openUntil ?? ""} onChange={(e) => set("openUntil", e.target.value)} disabled={saving} /></Field>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Contact</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="E-mail de contact"><Input type="email" value={draft.contactEmail ?? ""} onChange={(e) => set("contactEmail", e.target.value)} disabled={saving} /></Field>
          <Field label="Téléphone de contact"><Input value={draft.contactPhone ?? ""} onChange={(e) => set("contactPhone", e.target.value)} disabled={saving} /></Field>
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Photos</h2></CardHeader>
        <CardBody className="flex flex-col gap-5">
          <ImageUploader label="Logo" value={draft.logoUrl} onChange={(url) => set("logoUrl", url ?? undefined)} pathPrefix={`establishments/${initial?.name ?? "new"}`} square />
          <PhotoGallery label="Photos" value={draft.images ?? []} onChange={(images) => set("images", images)} pathPrefix={`establishments/${initial?.name ?? "new"}/photos`} />
        </CardBody>
      </Card>

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Statut</h2></CardHeader>
        <CardBody className="flex flex-col gap-3">
          <Checkbox label="Visible dans l'app" description="Décoché : la fiche reste privée." checked={draft.visible ?? false} onChange={(e) => set("visible", e.target.checked)} disabled={saving} />
          <Checkbox label="Partenaire" description="Active le badge partenaire et les évènements payants en points." checked={draft.partner ?? false} onChange={(e) => set("partner", e.target.checked)} disabled={saving} />
          <div className="grid grid-cols-2 gap-4 border-t border-border pt-3 text-sm sm:grid-cols-4">
            <ReadOnly label="Abonné Premium" value={draft.premium ? "Oui" : "Non"} />
            <ReadOnly label="Fondateur" value={draft.founder ? "Oui" : "Non"} />
            <ReadOnly label="Note moyenne" value={draft.rating?.toFixed(1) ?? "—"} />
            <ReadOnly label="Avis" value={String(draft.reviewsCount ?? 0)} />
          </div>
          {draft.ownerUid && <ReadOnly label="Propriétaire (uid)" value={draft.ownerUid} />}
        </CardBody>
      </Card>

      <div className="flex justify-end gap-3">
        <Button type="button" variant="secondary" onClick={onCancel} disabled={saving}>Annuler</Button>
        <Button type="submit" loading={saving} disabled={!canSave}>Enregistrer</Button>
      </div>
    </form>
  );
}

function ReadOnly({ label, value }: { label: string; value: string }) {
  return (
    <div className="flex flex-col">
      <span className="text-xs text-text-secondary">{label}</span>
      <span className="font-medium text-text">{value}</span>
    </div>
  );
}
