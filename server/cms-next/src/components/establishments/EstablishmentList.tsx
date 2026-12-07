"use client";

import { useRouter } from "next/navigation";
import type { WithId } from "@/lib/firebase/hooks";
import type { Establishment } from "@/lib/establishments";
import { Table, type Selection } from "@/components/ui/Table";
import { Badge } from "@/components/ui/Badge";
import { Spinner, EmptyState } from "@/components/ui/Feedback";

export function EstablishmentList({ basePath, rows, loading, selection }: { basePath: string; rows: (Establishment & WithId)[]; loading: boolean; selection?: Selection }) {
  const router = useRouter();

  if (loading) return <div className="flex justify-center py-14"><Spinner className="size-8" /></div>;
  if (rows.length === 0) return <EmptyState title="Aucun établissement" />;

  return (
    <Table
      rows={rows}
      selection={selection}
      onRowClick={(row) => router.push(`${basePath}/${row.id}`)}
      columns={[
        { key: "name", header: "Nom", render: (r) => <span className="font-medium text-text">{r.name}</span> },
        { key: "city", header: "Ville", render: (r) => r.city ?? "—" },
        { key: "badges", header: "Statut", render: (r) => (
          <div className="flex gap-1.5">
            {r.premium && <Badge tone="warning">Premium</Badge>}
            {r.founder && <Badge tone="info">Fondateur</Badge>}
            {r.partner && <Badge tone="success">Partenaire</Badge>}
            {!r.visible && <Badge tone="neutral">Masqué</Badge>}
          </div>
        ) },
        { key: "rating", header: "Note", render: (r) => r.rating?.toFixed(1) ?? "—" },
      ]}
    />
  );
}
