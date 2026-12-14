"use client";

import { useState } from "react";
import { useRouter } from "next/navigation";
import { usePaginatedCollection } from "@/lib/firebase/pagination";
import { presenceLabel, type UserAccount } from "@/lib/users";
import { PageHeader } from "@/components/ui/PageHeader";
import { Table } from "@/components/ui/Table";
import { Badge } from "@/components/ui/Badge";
import { Spinner, EmptyState } from "@/components/ui/Feedback";
import { SearchInput } from "@/components/ui/SearchInput";
import { Pager } from "@/components/ui/Pager";
import { ExportCsvButton } from "@/components/ui/ExportCsvButton";
import { BulkActionsBar } from "@/components/ui/BulkActionsBar";
import { Button } from "@/components/ui/Button";
import { useSelection } from "@/lib/useSelection";
import { DeleteAccountDialog } from "@/components/users/DeleteAccountDialog";

const USER_COLUMNS = [
  { header: "Prénom", value: (r: UserAccount) => r.firstname },
  { header: "Nom", value: (r: UserAccount) => r.lastname },
  { header: "Pseudo", value: (r: UserAccount) => r.pseudo },
  { header: "E-mail", value: (r: UserAccount) => r.email },
  { header: "Type", value: (r: UserAccount) => (r.userType === "pro" ? "Professionnel" : "Utilisateur") },
  { header: "Inscrit le", value: (r: UserAccount) => r.createdAt },
  { header: "Présence", value: (r: UserAccount) => presenceLabel(r) },
];

/** users/{uid} : lecture ici ; la suppression passe par la fonction serveur `adminDeleteAccount` (connexion, données et fichiers), jamais par Firestore. */
export default function UsersPage() {
  const router = useRouter();
  const [search, setSearch] = useState("");
  const [confirmingDelete, setConfirmingDelete] = useState(false);
  const { rows, loading, exportAll, pageIndex, hasNextPage, hasPrevPage, nextPage, prevPage } = usePaginatedCollection<UserAccount>({
    collectionPath: "users",
    orderByField: "createdAt",
    orderDirection: "desc",
    searchField: "email",
    searchTerm: search,
  });

  const selection = useSelection(rows);

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Comptes" />
      <div className="flex flex-wrap items-center justify-between gap-3">
        <SearchInput onSearch={setSearch} placeholder="Rechercher par e-mail…" />
        <ExportCsvButton filename="comptes.csv" columns={USER_COLUMNS} fetchRows={exportAll} />
      </div>
      <BulkActionsBar count={selection.count} onClear={selection.clear}>
        <Button size="sm" variant="destructive" onClick={() => setConfirmingDelete(true)}>Supprimer</Button>
      </BulkActionsBar>
      {loading ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun compte" />
        : (
          <Table
            rows={rows}
            selection={selection}
            onRowClick={(row) => router.push(`/users/${row.id}`)}
            columns={[
              { key: "name", header: "Nom", render: (r) => <span className="font-medium text-text">{[r.firstname, r.lastname].filter(Boolean).join(" ") || r.pseudo || "—"}</span> },
              { key: "email", header: "E-mail", render: (r) => r.email ?? "—" },
              { key: "type", header: "Type", render: (r) => <Badge tone={r.userType === "pro" ? "info" : "neutral"}>{r.userType === "pro" ? "Professionnel" : "Utilisateur"}</Badge> },
              { key: "createdAt", header: "Inscrit le", render: (r) => r.createdAt?.toLocaleDateString("fr-FR") ?? "—" },
              { key: "presence", header: "Présence", render: (r) => <Badge tone={r.online ? "success" : "neutral"}>{presenceLabel(r)}</Badge> },
            ]}
          />
        )}
      <DeleteAccountDialog uids={selection.ids} open={confirmingDelete} onClose={() => setConfirmingDelete(false)} onDone={selection.clear} />
      <Pager pageIndex={pageIndex} hasNextPage={hasNextPage} hasPrevPage={hasPrevPage} onPrev={prevPage} onNext={nextPage} />
    </div>
  );
}
