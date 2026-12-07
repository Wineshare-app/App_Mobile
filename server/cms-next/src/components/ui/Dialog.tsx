"use client";

import { type ReactNode, useEffect } from "react";
import { X } from "lucide-react";
import { cn } from "@/lib/cn";

/** Boîte de dialogue simple, fermée par le fond, la croix, ou Échap (sauf pendant `busy`). */
export function Dialog({ open, onClose, busy, maxWidth = "max-w-lg", title, children }: { open: boolean; onClose: () => void; busy?: boolean; maxWidth?: string; title: string; children: ReactNode }) {
  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => { if (e.key === "Escape" && !busy) onClose(); };
    document.addEventListener("keydown", onKey);
    return () => document.removeEventListener("keydown", onKey);
  }, [open, busy, onClose]);

  if (!open) return null;
  return (
    <div className="fixed inset-0 z-50 flex items-center justify-center bg-navy/40 p-4" onClick={() => !busy && onClose()}>
      <div className={cn("flex max-h-[85vh] w-full flex-col rounded-sheet bg-surface shadow-xl", maxWidth)} onClick={(e) => e.stopPropagation()}>
        <div className="flex items-center justify-between border-b border-border px-6 py-4">
          <h2 className="font-display text-lg font-bold text-text">{title}</h2>
          <button type="button" onClick={() => !busy && onClose()} className="rounded-full p-1 text-text-secondary hover:bg-surface-muted">
            <X className="size-5" />
          </button>
        </div>
        <div className="flex-1 overflow-y-auto px-6 py-5">{children}</div>
      </div>
    </div>
  );
}

export function DialogActions({ children }: { children: ReactNode }) {
  return <div className="flex justify-end gap-3 border-t border-border px-6 py-4">{children}</div>;
}
