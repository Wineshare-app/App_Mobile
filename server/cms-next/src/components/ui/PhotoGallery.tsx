"use client";

import Image from "next/image";
import { X } from "lucide-react";
import { ImageUploader } from "@/components/ui/ImageUploader";

/** Galerie de photos (tableau d'URLs) : une vignette par photo, retirable, plus une case pour en ajouter une. */
export function PhotoGallery({ value, onChange, pathPrefix, label }: { value: string[]; onChange: (urls: string[]) => void; pathPrefix: string; label?: string }) {
  return (
    <div className="flex flex-col gap-2">
      {label && <span className="text-sm font-medium text-text">{label}</span>}
      <div className="flex flex-wrap gap-3">
        {value.map((url, i) => (
          <div key={url + i} className="relative size-28 overflow-hidden rounded-field border border-border">
            <Image src={url} alt="" fill className="object-cover" unoptimized />
            <button
              type="button"
              onClick={() => onChange(value.filter((_, j) => j !== i))}
              className="absolute right-1 top-1 rounded-full bg-navy/60 p-1 text-white hover:bg-navy/80"
              aria-label="Retirer la photo"
            >
              <X className="size-3.5" />
            </button>
          </div>
        ))}
        <ImageUploader square value={null} onChange={(url) => url && onChange([...value, url])} pathPrefix={pathPrefix} />
      </div>
    </div>
  );
}
