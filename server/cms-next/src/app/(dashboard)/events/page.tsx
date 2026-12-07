"use client";

import { useState } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { toast } from "sonner";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { bulkDelete } from "@/lib/firebase/bulk";
import { useSelection } from "@/lib/useSelection";
import type { PartnerEvent } from "@/lib/events";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Table } from "@/components/ui/Table";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";
import { BulkActionsBar } from "@/components/ui/BulkActionsBar";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

const EVENT_COLUMNS = [
  { header: "Titre", value: (r: PartnerEvent) => r.title },
  { header: "Établissement", value: (r: PartnerEvent) => r.establishmentName },
  { header: "Début", value: (r: PartnerEvent) => r.startAt },
  { header: "Places", value: (r: PartnerEvent) => r.capacity },
  { header: "Inscrits", value: (r: PartnerEvent) => r.registeredCount },
];

/** events/{id} des fiches partenaires (`partner == true`). */
export default function EventsPage() {
  const router = useRouter();
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<PartnerEvent>({
    collectionPath: "events",
    filter: { field: "partner", op: "==", value: true },
    orderByField: "startAt",
    orderDirection: "desc",
    searchField: "title",
    searchTerm: search,
  });
  const selection = useSelection(rows);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [busy, setBusy] = useState(false);

  const remove = async () => {
    setBusy(true);
    try {
      await bulkDelete("events", selection.ids);
      toast.success(`${selection.count} évènement(s) supprimé(s).`);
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
      <PageHeader title="Évènements partenaires" actions={<Link href="/events/new"><Button>Nouvel évènement</Button></Link>} />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par titre…" />
        <ExportCsvButton filename="evenements.csv" columns={EVENT_COLUMNS} fetchRows={exportAll} />
      </div>
      <BulkActionsBar count={selection.count} onClear={selection.clear}>
        <Button size="sm" variant="destructive" disabled={busy} onClick={() => setConfirmingDelete(true)}>Supprimer</Button>
      </BulkActionsBar>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun évènement" />
        : (
          <Table
            rows={rows}
            selection={selection}
            onRowClick={(row) => router.push(`/events/${row.id}`)}
            columns={[
              { key: "title", header: "Titre", render: (r) => <span className="font-medium text-text">{r.title}</span> },
              { key: "establishment", header: "Établissement", render: (r) => r.establishmentName ?? r.establishmentId },
              { key: "startAt", header: "Début", render: (r) => r.startAt?.toLocaleString("fr-FR", { dateStyle: "medium", timeStyle: "short" }) ?? "—" },
              { key: "capacity", header: "Places", render: (r) => `${r.registeredCount ?? 0} / ${r.capacity}` },
            ]}
          />
        )}
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={busy} title={`Supprimer ${selection.count} évènement(s) ?`}>
        <p className="text-sm text-text-secondary">Cette action est définitive.</p>
        <DialogActions>
          <Button variant="secondary" disabled={busy} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={busy} onClick={remove}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
