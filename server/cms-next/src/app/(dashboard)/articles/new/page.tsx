"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { addDoc, collection, serverTimestamp } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { checkArticleBody } from "@/lib/article_body";
import { normalizeTags } from "@/lib/normalize";
import { ArticleForm, type ArticleDraft } from "@/components/articles/ArticleForm";
import { PageHeader } from "@/components/ui/PageHeader";

export default function NewArticlePage() {
  const router = useRouter();
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const save = async (draft: ArticleDraft) => {
    const bodyError = checkArticleBody(String(draft.body ?? ""));
    if (bodyError !== null) return setError(bodyError);
    setSaving(true);
    setError(null);
    try {
      const ref = await addDoc(collection(db(), "articles"), {
        ...draft, tags: normalizeTags(draft.tags), publishedAt: draft.publishedAt ?? new Date(), createdAt: serverTimestamp(),
      });
      router.push(`/articles/${ref.id}`);
    } catch {
      setError("La création a échoué. Réessayez.");
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="flex max-w-3xl flex-col gap-6">
      <PageHeader title="Nouvel article" />
      <ArticleForm saving={saving} error={error} onSave={save} onCancel={() => router.push("/articles")} />
    </div>
  );
}
