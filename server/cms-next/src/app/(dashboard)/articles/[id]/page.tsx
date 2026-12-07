"use client";

import { useMemo, useState } from "react";
import { useParams, useRouter } from "next/navigation";
import { toast } from "sonner";
import { deleteDoc, doc, updateDoc } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useDocumentData } from "@/lib/firebase/hooks";
import { checkArticleBody } from "@/lib/article_body";
import { normalizeTags } from "@/lib/normalize";
import type { Article } from "@/lib/articles";
import { ArticleForm, type ArticleDraft } from "@/components/articles/ArticleForm";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Spinner, Alert } from "@/components/ui/Feedback";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

export default function ArticleDetailPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const ref = useMemo(() => doc(db(), "articles", id), [id]);
  const { data: article, error: loadError } = useDocumentData<Article>(ref);
  const [saving, setSaving] = useState(false);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [deleting, setDeleting] = useState(false);

  if (loadError) return <Alert tone="error">L&apos;article n&apos;a pas pu être lu.</Alert>;
  if (article === undefined) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (article === null) return <Alert tone="error">Cet article n&apos;existe plus.</Alert>;

  const save = async (draft: ArticleDraft) => {
    const bodyError = checkArticleBody(String(draft.body ?? ""));
    if (bodyError !== null) return setSaveError(bodyError);
    setSaving(true);
    setSaveError(null);
    try {
      await updateDoc(ref, { ...draft, tags: normalizeTags(draft.tags), publishedAt: draft.publishedAt ?? new Date() });
      toast.success("Article enregistré.");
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
      toast.success("Article supprimé.");
      router.push("/articles");
    } catch {
      toast.error("La suppression a échoué.");
      setDeleting(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title={article.title || "Article"} actions={<Button variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer</Button>} />
      <ArticleForm initial={article} saving={saving} error={saveError} onSave={save} onCancel={() => router.push("/articles")} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={deleting} title="Supprimer cet article ?">
        <p className="text-sm text-text-secondary">Cette action est définitive.</p>
        <DialogActions>
          <Button variant="secondary" disabled={deleting} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={deleting} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
