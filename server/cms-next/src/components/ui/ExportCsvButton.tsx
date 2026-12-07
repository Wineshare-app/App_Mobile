"use client";

import { useState } from "react";
import { Download } from "lucide-react";
import { toast } from "sonner";
import { downloadCsv, rowsToCsv } from "@/lib/csv";
import { Button } from "@/components/ui/Button";

/** Exporte TOUTES les lignes correspondant au filtre/recherche courant (pas seulement la page affichée). */
export function ExportCsvButton<T>({ filename, columns, fetchRows }: { filename: string; columns: { header: string; value: (row: T) => unknown }[]; fetchRows: () => Promise<T[]> }) {
  const [busy, setBusy] = useState(false);

  const run = async () => {
    setBusy(true);
    try {
      const rows = await fetchRows();
      if (rows.length === 0) {
        toast.info("Rien à exporter.");
        return;
      }
      downloadCsv(filename, rowsToCsv(rows, columns));
    } catch {
      toast.error("L'export a échoué. Réessayez.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <Button variant="secondary" size="sm" loading={busy} onClick={run}>
      <Download className="size-4" /> Exporter en CSV
    </Button>
  );
}
