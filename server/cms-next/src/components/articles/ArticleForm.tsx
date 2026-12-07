"use client";

import { useState } from "react";
import { checkArticleBody } from "@/lib/article_body";
import type { Article } from "@/lib/articles";
import { Field, Input, Textarea } from "@/components/ui/Field";
import { TagInput } from "@/components/ui/TagInput";
import { ImageUploader } from "@/components/ui/ImageUploader";
import { Button } from "@/components/ui/Button";
import { Card, CardBody, CardHeader } from "@/components/ui/Card";
import { Alert } from "@/components/ui/Feedback";

export type ArticleDraft = Partial<Article>;

const EMPTY: ArticleDraft = { title: "", category: "", excerpt: "", body: "", author: "Rédaction WineShare", tags: [] };

/** `publishedAt` : champ `<input type="date">` ↔ `Date` à minuit local. Vide = publié maintenant à l'enregistrement. */
const toDateInput = (d: Date | null | undefined): string => (d ? d.toISOString().slice(0, 10) : "");
const fromDateInput = (v: string): Date | undefined => (v ? new Date(`${v}T00:00:00`) : undefined);

export function ArticleForm({ initial, saving, error, onSave, onCancel }: { initial?: ArticleDraft | null; saving: boolean; error: string | null; onSave: (draft: ArticleDraft) => void; onCancel: () => void }) {
  const [draft, setDraft] = useState<ArticleDraft>({ ...EMPTY, ...initial });
  const set = <K extends keyof ArticleDraft>(key: K, value: ArticleDraft[K]) => setDraft((d) => ({ ...d, [key]: value }));

  const bodyError = draft.body?.trim() ? checkArticleBody(draft.body) : null;
  const titleOk = Boolean(draft.title?.trim()) && (draft.title?.length ?? 0) <= 140;
  const excerptOk = Boolean(draft.excerpt?.trim()) && (draft.excerpt?.length ?? 0) <= 300;
  const canSave = titleOk && excerptOk && Boolean(draft.category?.trim()) && Boolean(draft.author?.trim()) && bodyError === null && !saving;

  return (
    <form onSubmit={(e) => { e.preventDefault(); if (canSave) onSave(draft); }} className="flex flex-col gap-6">
      {error && <Alert tone="error">{error}</Alert>}

      <Card>
        <CardHeader><h2 className="font-display text-base font-bold">Article</h2></CardHeader>
        <CardBody className="grid grid-cols-1 gap-4 sm:grid-cols-2">
          <Field label="Titre" required error={!titleOk && draft.title ? "140 caractères au plus." : null}>
            <Input value={draft.title ?? ""} maxLength={140} onChange={(e) => set("title", e.target.value)} disabled={saving} />
          </Field>
          <Field label="Catégorie" required description="Libre (ex. Conseils, Régions).">
            <Input value={draft.category ?? ""} onChange={(e) => set("category", e.target.value)} disabled={saving} />
          </Field>
          <div className="sm:col-span-2">
            <Field label="Tags" description="Mots-clés libres : ils servent au filtre du blog dans l'app.">
              <TagInput value={draft.tags ?? []} onChange={(tags) => set("tags", tags)} placeholder="Appuyez sur Entrée pour ajouter" />
            </Field>
          </div>
          <div className="sm:col-span-2">
            <Field label="Résumé" required error={!excerptOk && draft.excerpt ? "300 caractères au plus." : null} description="Deux phrases au plus, affichées dans la liste.">
              <Textarea value={draft.excerpt ?? ""} maxLength={300} onChange={(e) => set("excerpt", e.target.value)} disabled={saving} />
            </Field>
          </div>
          <div className="sm:col-span-2">
            <Field label="Texte" required error={bodyError} description="HTML simple : <p>, <br>, <b>, <strong> uniquement. Toute autre balise est refusée.">
              <Textarea className="min-h-48 font-mono text-xs" value={draft.body ?? ""} onChange={(e) => set("body", e.target.value)} disabled={saving} />
            </Field>
          </div>
          <div className="sm:col-span-2">
            <ImageUploader label="Image" value={draft.image} onChange={(url) => set("image", url ?? undefined)} pathPrefix="articles" />
          </div>
          <Field label="Auteur" required><Input value={draft.author ?? ""} onChange={(e) => set("author", e.target.value)} disabled={saving} /></Field>
          <Field label="Minutes de lecture"><Input type="number" min={1} max={60} step={1} value={draft.readingMinutes ?? ""} onChange={(e) => set("readingMinutes", Number(e.target.value) || undefined)} disabled={saving} /></Field>
          <ImageUploader label="Photo de l'auteur" value={draft.authorImage} onChange={(url) => set("authorImage", url ?? undefined)} pathPrefix="articles/authors" square />
          <Field label="Publié le" description="Vide = publié maintenant. Une date future programme la publication.">
            <Input type="date" value={toDateInput(draft.publishedAt)} onChange={(e) => set("publishedAt", fromDateInput(e.target.value))} disabled={saving} />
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
