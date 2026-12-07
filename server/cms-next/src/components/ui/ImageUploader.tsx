"use client";

import { useRef, useState } from "react";
import Image from "next/image";
import { ImagePlus, Loader2, X } from "lucide-react";
import { uploadImage } from "@/lib/firebase/upload";
import { cn } from "@/lib/cn";

const MAX_BYTES = 5 * 1024 * 1024;

/** Une image : aperçu, envoi vers `pathPrefix/<nom unique>`, bouton de retrait. `onChange` reçoit l'URL de téléchargement (ou `null`). */
export function ImageUploader({ value, onChange, pathPrefix, square, label }: { value: string | null | undefined; onChange: (url: string | null) => void; pathPrefix: string; square?: boolean; label?: string }) {
  const input = useRef<HTMLInputElement>(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const choose = async (file: File | undefined) => {
    if (!file) return;
    setError(null);
    if (!file.type.startsWith("image/")) return setError("Fichier non accepté : choisissez une image.");
    if (file.size > MAX_BYTES) return setError("Image trop lourde (5 Mo maximum).");
    setBusy(true);
    try {
      const url = await uploadImage(`${pathPrefix}/${Date.now()}-${file.name}`, file);
      onChange(url);
    } catch {
      setError("L'envoi a échoué. Réessayez.");
    } finally {
      setBusy(false);
      if (input.current) input.current.value = "";
    }
  };

  return (
    <div className="flex flex-col gap-2">
      {label && <span className="text-sm font-medium text-text">{label}</span>}
      <div className={cn("relative flex items-center justify-center overflow-hidden rounded-field border border-dashed border-border bg-surface-muted", square ? "size-28" : "aspect-[333/130] w-full max-w-sm")}>
        {value ? (
          <Image src={value} alt="" fill className="object-cover" unoptimized />
        ) : busy ? (
          <Loader2 className="size-6 animate-spin text-text-secondary" />
        ) : (
          <button type="button" onClick={() => input.current?.click()} className="flex flex-col items-center gap-1 text-text-secondary">
            <ImagePlus className="size-6" />
            <span className="text-xs">Ajouter une image</span>
          </button>
        )}
        {value && (
          <button type="button" onClick={() => onChange(null)} className="absolute right-2 top-2 rounded-full bg-navy/60 p-1 text-white hover:bg-navy/80" aria-label="Retirer l'image">
            <X className="size-4" />
          </button>
        )}
      </div>
      <input ref={input} type="file" accept="image/*" className="hidden" onChange={(e) => choose(e.target.files?.[0])} />
      {value && (
        <button type="button" onClick={() => input.current?.click()} className="self-start text-xs font-medium text-primary-dark underline">
          Remplacer
        </button>
      )}
      {error && <p className="text-xs text-danger">{error}</p>}
    </div>
  );
}
