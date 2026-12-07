"use client";

import { useEffect, useState } from "react";
import { Search } from "lucide-react";

/** Champ de recherche débattu (300 ms) : `onSearch` ne reçoit le terme (rogné) qu'une fois la saisie stabilisée. */
export function SearchInput({ onSearch, placeholder = "Rechercher…" }: { onSearch: (term: string) => void; placeholder?: string }) {
  const [value, setValue] = useState("");

  useEffect(() => {
    const id = setTimeout(() => onSearch(value.trim()), 300);
    return () => clearTimeout(id);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value]);

  return (
    <div className="relative w-full max-w-xs">
      <Search className="absolute left-3 top-1/2 size-4 -translate-y-1/2 text-text-muted" />
      <input
        value={value}
        onChange={(e) => setValue(e.target.value)}
        placeholder={placeholder}
        className="w-full rounded-field border border-border bg-surface py-2 pl-9 pr-3 text-sm outline-none focus:border-primary"
      />
    </div>
  );
}
