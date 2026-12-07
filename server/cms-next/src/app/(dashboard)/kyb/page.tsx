"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { KYB_STATUSES, kybStatusLabel, kybStatusTone, type KybDossier } from "@/lib/kyb";
import { PageHeader } from "@/components/ui/PageHeader";
import { Table } from "@/components/ui/Table";
import { Badge, type BadgeTone } from "@/components/ui/Badge";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";

const TONE_MAP: Record<(typeof KYB_STATUSES)[number]["tone"] | "neutral", BadgeTone> = {
  warning: "warning", success: "success", danger: "danger", neutral: "neutral",
};

const KYB_COLUMNS = [
  { header: "Raison sociale", value: (r: KybDossier) => r.companyName },
  { header: "Nom", value: (r: KybDossier) => r.lastName },
  { header: "Prénom", value: (r: KybDossier) => r.firstName },
  { header: "Statut", value: (r: KybDossier) => kybStatusLabel(r.kybStatus) },
  { header: "Soumis le", value: (r: KybDossier) => r.submittedAt },
];

/** kyb/{uid} (id du document = uid du professionnel). La décision se prend sur la fiche, pas dans cette liste. */
export default function KybPage() {
  const router = useRouter();
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<KybDossier>({
    collectionPath: "kyb",
    orderByField: "submittedAt",
    orderDirection: "desc",
    searchField: "companyName",
    searchTerm: search,
  });

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Dossiers KYB" />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par raison sociale…" />
        <ExportCsvButton filename="dossiers-kyb.csv" columns={KYB_COLUMNS} fetchRows={exportAll} />
      </div>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun dossier" />
        : (
          <Table
            rows={rows}
            onRowClick={(row) => router.push(`/kyb/${row.id}`)}
            columns={[
              { key: "company", header: "Raison sociale", render: (r) => <span className="font-medium text-text">{r.companyName || "—"}</span> },
              { key: "contact", header: "Contact", render: (r) => [r.firstName, r.lastName].filter(Boolean).join(" ") || "—" },
              { key: "status", header: "Statut", render: (r) => <Badge tone={TONE_MAP[kybStatusTone(r.kybStatus)]}>{kybStatusLabel(r.kybStatus)}</Badge> },
              { key: "submittedAt", header: "Soumis le", render: (r) => r.submittedAt?.toLocaleString("fr-FR", { dateStyle: "medium", timeStyle: "short" }) ?? "—" },
            ]}
          />
        )}
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />
    </div>
  );
}
