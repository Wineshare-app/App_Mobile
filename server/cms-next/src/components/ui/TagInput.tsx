"use client";

import { useState } from "react";
import { X } from "lucide-react";
import { Input } from "@/components/ui/Field";

/** Tags libres : Entrée ou virgule ajoute, croix retire. Normalisés (espaces, majuscule, doublons) à l'enregistrement. */
export function TagInput({ value, onChange, placeholder }: { value: string[]; onChange: (tags: string[]) => void; placeholder?: string }) {
  const [draft, setDraft] = useState("");

  const commit = () => {
    const clean = draft.trim();
    if (clean !== "") onChange([...value, clean]);
    setDraft("");
  };

  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap gap-2">
        {value.map((tag, i) => (
          <span key={tag + i} className="flex items-center gap-1 rounded-chip bg-primary-light px-3 py-1 text-xs font-medium text-primary-dark">
            {tag}
            <button type="button" onClick={() => onChange(value.filter((_, j) => j !== i))}><X className="size-3" /></button>
          </span>
        ))}
      </div>
      <Input
        value={draft}
        placeholder={placeholder}
        onChange={(e) => setDraft(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === "Enter" || e.key === ",") { e.preventDefault(); commit(); }
        }}
        onBlur={commit}
      />
    </div>
  );
}
