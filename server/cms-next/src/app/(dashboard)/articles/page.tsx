"use client";

import { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { toast } from "sonner";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { bulkDelete } from "@/lib/firebase/bulk";
import { useSelection } from "@/lib/useSelection";
import type { Article } from "@/lib/articles";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Table } from "@/components/ui/Table";
import { Badge } from "@/components/ui/Badge";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";
import { BulkActionsBar } from "@/components/ui/BulkActionsBar";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

const ARTICLE_COLUMNS = [
  { header: "Titre", value: (r: Article) => r.title },
  { header: "Catégorie", value: (r: Article) => r.category },
  { header: "Auteur", value: (r: Article) => r.author },
  { header: "Publié le", value: (r: Article) => r.publishedAt },
];

/** articles/{id} : lus par l'app (50 derniers dont `publishedAt <= maintenant`). */
export default function ArticlesPage() {
  const router = useRouter();
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<Article>({
    collectionPath: "articles",
    orderByField: "publishedAt",
    orderDirection: "desc",
    searchField: "title",
    searchTerm: search,
  });
  const selection = useSelection(rows);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [busy, setBusy] = useState(false);
  const now = Date.now();

  const remove = async () => {
    setBusy(true);
    try {
      await bulkDelete("articles", selection.ids);
      toast.success(`${selection.count} article(s) supprimé(s).`);
      selection.clear();
    } catch {
      toast.error("La suppression a échoué.");
    } finally {
      setBusy(false);
      setConfirmingDelete(false);
    }
  };

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Articles du blog" actions={<Link href="/articles/new"><Button>Nouvel article</Button></Link>} />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par titre…" />
        <ExportCsvButton filename="articles.csv" columns={ARTICLE_COLUMNS} fetchRows={exportAll} />
      </div>
      <BulkActionsBar count={selection.count} onClear={selection.clear}>
        <Button size="sm" variant="destructive" disabled={busy} onClick={() => setConfirmingDelete(true)}>Supprimer</Button>
      </BulkActionsBar>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun article" />
        : (
          <Table
            rows={rows}
            selection={selection}
            onRowClick={(row) => router.push(`/articles/${row.id}`)}
            columns={[
              { key: "title", header: "Titre", render: (r) => <span className="font-medium text-text">{r.title}</span> },
              { key: "category", header: "Catégorie", render: (r) => r.category },
              { key: "author", header: "Auteur", render: (r) => r.author },
              { key: "status", header: "Statut", render: (r) => (
                !r.publishedAt || r.publishedAt.getTime() <= now ? <Badge tone="success">Publié</Badge> : <Badge tone="warning">Programmé</Badge>
              ) },
            ]}
          />
        )}
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={busy} title={`Supprimer ${selection.count} article(s) ?`}>
        <p className="text-sm text-text-secondary">Cette action est définitive.</p>
        <DialogActions>
          <Button variant="secondary" disabled={busy} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={busy} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
