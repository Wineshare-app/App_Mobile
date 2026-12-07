"use client";

import { cn } from "@/lib/cn";

/** Sélecteur multiple à puces, borné à `max` choix (catalogue figé de l'app). */
export function TagPicker({ options, value, onChange, max }: { options: readonly string[]; value: string[]; onChange: (tags: string[]) => void; max: number }) {
  const toggle = (tag: string) => {
    if (value.includes(tag)) return onChange(value.filter((t) => t !== tag));
    if (value.length >= max) return;
    onChange([...value, tag]);
  };

  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap gap-2">
        {options.map((tag) => {
          const selected = value.includes(tag);
          return (
            <button
              key={tag}
              type="button"
              onClick={() => toggle(tag)}
              disabled={!selected && value.length >= max}
              className={cn(
                "rounded-chip border px-3 py-1.5 text-xs font-medium transition-colors disabled:opacity-40",
                selected ? "border-primary bg-primary-light text-primary-dark" : "border-border bg-surface text-text-secondary hover:border-primary",
              )}
            >
              {tag}
            </button>
          );
        })}
      </div>
      <p className="text-xs text-text-muted">{value.length} / {max} sélectionnés</p>
    </div>
  );
}
