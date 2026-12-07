"use client";

import { useMemo } from "react";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { collection, orderBy, query } from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { useCollectionData } from "@/lib/firebase/hooks";
import { SALON_STATUS_LABELS, salonStatus, type Salon } from "@/lib/salons";
import { PageHeader } from "@/components/ui/PageHeader";
import { Button } from "@/components/ui/Button";
import { Table } from "@/components/ui/Table";
import { Spinner, EmptyState, Alert } from "@/components/ui/Feedback";

const day = (d?: Date) => d?.toLocaleDateString("fr-FR", { dateStyle: "medium" }) ?? "—";

export default function SalonsPage() {
  const router = useRouter();
  const all = useMemo(() => query(collection(db(), "salons"), orderBy("startAt", "desc")), []);
  const { data: rows, error } = useCollectionData<Salon>(all);

  return (
    <div className="flex flex-col gap-4">
      <PageHeader title="Salons" actions={<Link href="/salons/new"><Button>Nouveau salon</Button></Link>} />
      {error ? <Alert tone="error">Les salons n&apos;ont pas pu être lus.</Alert>
        : !rows ? <div className="flex justify-center py-14"><Spinner className="size-8" /></div>
        : rows.length === 0 ? <EmptyState title="Aucun salon" />
        : (
          <Table
            rows={rows}
            onRowClick={(row) => router.push(`/salons/${row.id}`)}
            columns={[
              { key: "name", header: "Nom", render: (r) => <span className="font-medium text-text">{r.name}</span> },
              { key: "city", header: "Ville", render: (r) => r.city || "—" },
              { key: "dates", header: "Dates", render: (r) => `${day(r.startAt)} → ${day(r.endAt)}` },
              { key: "status", header: "Statut", render: (r) => SALON_STATUS_LABELS[salonStatus(r)] },
              { key: "visible", header: "Publié", render: (r) => (r.visible ? "Oui" : "Non") },
            ]}
          />
        )}
    </div>
  );
}
