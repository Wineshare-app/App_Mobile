"use client";

import { useState } from "react";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { PageHeader } from "@/components/ui/PageHeader";
import { Table } from "@/components/ui/Table";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";

interface ProWaitlistEntry {
  email: string;
  establishmentName: string;
  postalCode: string;
  city?: string;
  createdAt: Date;
}

const WAITLIST_COLUMNS = [
  { header: "Établissement", value: (r: ProWaitlistEntry) => r.establishmentName },
  { header: "Code postal", value: (r: ProWaitlistEntry) => r.postalCode },
  { header: "Ville", value: (r: ProWaitlistEntry) => r.city },
  { header: "E-mail", value: (r: ProWaitlistEntry) => r.email },
  { header: "Inscrit le", value: (r: ProWaitlistEntry) => r.createdAt },
];

/**
 * proWaitlist/{uid} : pros dont l'établissement est hors des zones ouvertes, pré-inscrits depuis l'app pro.
 * LECTURE SEULE : écrit par le pro lui-même (règles Firestore), à contacter à l'ouverture de sa région.
 */
export default function WaitlistPage() {
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<ProWaitlistEntry>({
    collectionPath: "proWaitlist",
    orderByField: "createdAt",
    orderDirection: "desc",
    searchField: "establishmentName",
    searchTerm: search,
  });

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Pré-inscriptions pros" description="Établissements hors des zones ouvertes, à contacter à l'ouverture de leur région." />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par établissement…" />
        <ExportCsvButton filename="pre-inscriptions-pros.csv" columns={WAITLIST_COLUMNS} fetchRows={exportAll} />
      </div>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucune pré-inscription" />
        : (
          <Table
            rows={rows}
            columns={[
              { key: "establishment", header: "Établissement", render: (r) => <span className="font-medium text-text">{r.establishmentName}</span> },
              { key: "place", header: "Lieu", render: (r) => [r.postalCode, r.city].filter(Boolean).join(" ") },
              { key: "email", header: "E-mail", render: (r) => r.email },
              { key: "createdAt", header: "Inscrit le", render: (r) => r.createdAt?.toLocaleDateString("fr-FR") ?? "—" },
            ]}
          />
        )}
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />
    </div>
  );
}
