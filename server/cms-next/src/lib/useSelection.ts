"use client";

import { useCallback, useMemo, useState } from "react";
import type { Selection } from "@/components/ui/Table";

/** Sélection multiple pour une table : coche une ligne, toutes les lignes visibles, ou se vide quand elles changent de page. */
export function useSelection(rows: { id: string }[]): Selection & { clear: () => void; count: number; ids: string[] } {
  const [selected, setSelected] = useState<Set<string>>(new Set());

  const onToggle = useCallback((id: string) => {
    setSelected((prev) => {
      const next = new Set(prev);
      if (next.has(id)) next.delete(id); else next.add(id);
      return next;
    });
  }, []);

  const onToggleAll = useCallback(() => {
    setSelected((prev) => {
      const allSelected = rows.length > 0 && rows.every((r) => prev.has(r.id));
      return allSelected ? new Set() : new Set(rows.map((r) => r.id));
    });
  }, [rows]);

  const clear = useCallback(() => setSelected(new Set()), []);
  const ids = useMemo(() => Array.from(selected), [selected]);

  return { selected, onToggle, onToggleAll, clear, count: selected.size, ids };
}
