"use client";

import { useState } from "react";
import { toast } from "sonner";
import { normalizeName } from "@/lib/normalize";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { bulkUpdate } from "@/lib/firebase/bulk";
import { useSelection } from "@/lib/useSelection";
import type { Establishment } from "@/lib/establishments";
import { PageHeader } from "@/components/ui/PageHeader";
import { EstablishmentList } from "@/components/establishments/EstablishmentList";
import { Button } from "@/components/ui/Button";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";
import { BulkActionsBar } from "@/components/ui/BulkActionsBar";
import { DeleteEstablishmentsDialog } from "@/components/establishments/DeleteEstablishmentsDialog";

const ESTABLISHMENT_COLUMNS = [
  { header: "Nom", value: (r: Establishment) => r.name },
  { header: "Ville", value: (r: Establishment) => r.city },
  { header: "Code postal", value: (r: Establishment) => r.postalCode },
  { header: "Partenaire", value: (r: Establishment) => (r.partner ? "Oui" : "Non") },
  { header: "Visible", value: (r: Establishment) => (r.visible ? "Oui" : "Non") },
  { header: "Note", value: (r: Establishment) => r.rating },
  { header: "Avis", value: (r: Establishment) => r.reviewsCount },
];

/** Toutes les fiches, pour activer `partner` sur une fiche créée par un pro ou masquer une fiche. Pas de création ici ; la suppression passe par la fonction serveur (fiche, évènements, promotions, photos). */
export default function AllEstablishmentsPage() {
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<Establishment>({
    collectionPath: "establishments",
    orderByField: "name",
    searchField: "nameNormalized",
    searchTerm: search ? normalizeName(search) : "",
  });
  const selection = useSelection(rows);
  const [busy, setBusy] = useState(false);
  const [confirmingDelete, setConfirmingDelete] = useState(false);

  const runBulk = async (action: () => Promise<void>) => {
    setBusy(true);
    try {
      await action();
      toast.success(`${selection.count} fiche(s) mise(s) à jour.`);
      selection.clear();
    } catch {
      toast.error("L'action groupée a échoué. Réessayez.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Tous les établissements" />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par nom…" />
        <ExportCsvButton filename="tous-les-etablissements.csv" columns={ESTABLISHMENT_COLUMNS} fetchRows={exportAll} />
      </div>
      <BulkActionsBar count={selection.count} onClear={selection.clear}>
        <Button size="sm" variant="secondary" disabled={busy} onClick={() => runBulk(() => bulkUpdate("establishments", selection.ids, { partner: true }))}>Rendre partenaire</Button>
        <Button size="sm" variant="secondary" disabled={busy} onClick={() => runBulk(() => bulkUpdate("establishments", selection.ids, { visible: true }))}>Afficher</Button>
        <Button size="sm" variant="secondary" disabled={busy} onClick={() => runBulk(() => bulkUpdate("establishments", selection.ids, { visible: false }))}>Masquer</Button>
        <Button size="sm" variant="destructive" disabled={busy} onClick={() => setConfirmingDelete(true)}>Supprimer</Button>
      </BulkActionsBar>
      <EstablishmentList basePath="/establishments/all" rows={rows} loading={loading} selection={selection} />
      <DeleteEstablishmentsDialog ids={selection.ids} open={confirmingDelete} onClose={() => setConfirmingDelete(false)} onDone={selection.clear} />
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />
    </div>
  );
}
