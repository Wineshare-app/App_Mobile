"use client";

import { useState } from "react";
import Link from "next/link";
import { toast } from "sonner";
import { normalizeName } from "@/lib/normalize";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { bulkUpdate } from "@/lib/firebase/bulk";
import { deleteEstablishment } from "@/lib/admin_delete";
import { useSelection } from "@/lib/useSelection";
import type { Establishment } from "@/lib/establishments";
import { PageHeader } from "@/components/ui/PageHeader";
import { EstablishmentList } from "@/components/establishments/EstablishmentList";
import { Button } from "@/components/ui/Button";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";
import { BulkActionsBar } from "@/components/ui/BulkActionsBar";
import { Dialog, DialogActions } from "@/components/ui/Dialog";

const ESTABLISHMENT_COLUMNS = [
  { header: "Nom", value: (r: Establishment) => r.name },
  { header: "Ville", value: (r: Establishment) => r.city },
  { header: "Code postal", value: (r: Establishment) => r.postalCode },
  { header: "Visible", value: (r: Establishment) => (r.visible ? "Oui" : "Non") },
  { header: "Note", value: (r: Establishment) => r.rating },
  { header: "Avis", value: (r: Establishment) => r.reviewsCount },
];

/** establishments/{id} avec `partner == true` : création, modification et suppression par un administrateur (règles). */
export default function PartnerEstablishmentsPage() {
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<Establishment>({
    collectionPath: "establishments",
    filter: { field: "partner", op: "==", value: true },
    orderByField: "name",
    searchField: "nameNormalized",
    searchTerm: search ? normalizeName(search) : "",
  });
  const selection = useSelection(rows);
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const [busy, setBusy] = useState(false);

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
      setConfirmingDelete(false);
    }
  };

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Établissements partenaires" actions={<Link href="/establishments/partner/new"><Button>Nouvel établissement</Button></Link>} />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par nom…" />
        <ExportCsvButton filename="establissements-partenaires.csv" columns={ESTABLISHMENT_COLUMNS} fetchRows={exportAll} />
      </div>
      <BulkActionsBar count={selection.count} onClear={selection.clear}>
        <Button size="sm" variant="secondary" disabled={busy} onClick={() => runBulk(() => bulkUpdate("establishments", selection.ids, { visible: true }))}>Afficher</Button>
        <Button size="sm" variant="secondary" disabled={busy} onClick={() => runBulk(() => bulkUpdate("establishments", selection.ids, { visible: false }))}>Masquer</Button>
        <Button size="sm" variant="destructive" disabled={busy} onClick={() => setConfirmingDelete(true)}>Supprimer</Button>
      </BulkActionsBar>
      <EstablishmentList basePath="/establishments/partner" rows={rows} loading={loading} selection={selection} />
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />

      <Dialog open={confirmingDelete} onClose={() => setConfirmingDelete(false)} busy={busy} title={`Supprimer ${selection.count} établissement(s) ?`}>
        <p className="text-sm text-text-secondary">Cette action est définitive. Les fiches, leurs cartes des vins, avis, évènements, promotions et photos seront supprimés. Les comptes des professionnels sont conservés.</p>
        <DialogActions>
          <Button variant="secondary" disabled={busy} onClick={() => setConfirmingDelete(false)}>Annuler</Button>
          <Button variant="destructive" loading={busy} onClick={() => runBulk(async () => { for (const id of selection.ids) await deleteEstablishment(id); })}>Supprimer</Button>
        </DialogActions>
      </Dialog>
    </div>
  );
}
