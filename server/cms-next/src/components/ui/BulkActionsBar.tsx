"use client";

import type { ReactNode } from "react";
import { X } from "lucide-react";

/** Barre contextuelle affichée dès qu'une ligne est sélectionnée : nombre sélectionné, actions, fermeture = vider la sélection. */
export function BulkActionsBar({ count, onClear, children }: { count: number; onClear: () => void; children: ReactNode }) {
  if (count === 0) return null;
  return (
    <div className="flex items-center justify-between rounded-field border border-primary bg-primary-light px-4 py-2.5">
      <div className="flex items-center gap-2">
        <button type="button" onClick={onClear} className="rounded-full p-0.5 hover:bg-white/40" aria-label="Vider la sélection">
          <X className="size-4 text-primary-dark" />
        </button>
        <span className="text-sm font-medium text-primary-dark">{count} sélectionné{count > 1 ? "s" : ""}</span>
      </div>
      <div className="flex gap-2">{children}</div>
    </div>
  );
}
