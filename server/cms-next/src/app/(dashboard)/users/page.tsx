"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import type { UserAccount } from "@/lib/users";
import { PageHeader } from "@/components/ui/PageHeader";
import { Table } from "@/components/ui/Table";
import { Badge } from "@/components/ui/Badge";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";

const USER_COLUMNS = [
  { header: "Prénom", value: (r: UserAccount) => r.firstname },
  { header: "Nom", value: (r: UserAccount) => r.lastname },
  { header: "Pseudo", value: (r: UserAccount) => r.pseudo },
  { header: "E-mail", value: (r: UserAccount) => r.email },
  { header: "Type", value: (r: UserAccount) => (r.userType === "pro" ? "Professionnel" : "Utilisateur") },
  { header: "Inscrit le", value: (r: UserAccount) => r.createdAt },
];

/** users/{uid} en LECTURE SEULE : la suppression ou le blocage d'un compte passent par des fonctions serveur, pas par ce back-office. */
export default function UsersPage() {
  const router = useRouter();
  const [search, setSearch] = useState("");
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<UserAccount>({
    collectionPath: "users",
    orderByField: "createdAt",
    orderDirection: "desc",
    searchField: "email",
    searchTerm: search,
  });

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Comptes" />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par e-mail…" />
        <ExportCsvButton filename="comptes.csv" columns={USER_COLUMNS} fetchRows={exportAll} />
      </div>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun compte" />
        : (
          <Table
            rows={rows}
            onRowClick={(row) => router.push(`/users/${row.id}`)}
            columns={[
              { key: "name", header: "Nom", render: (r) => <span className="font-medium text-text">{[r.firstname, r.lastname].filter(Boolean).join(" ") || r.pseudo || "—"}</span> },
              { key: "email", header: "E-mail", render: (r) => r.email ?? "—" },
              { key: "type", header: "Type", render: (r) => <Badge tone={r.userType === "pro" ? "info" : "neutral"}>{r.userType === "pro" ? "Professionnel" : "Utilisateur"}</Badge> },
              { key: "createdAt", header: "Inscrit le", render: (r) => r.createdAt?.toLocaleDateString("fr-FR") ?? "—" },
            ]}
          />
        )}
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />
    </div>
  );
}
