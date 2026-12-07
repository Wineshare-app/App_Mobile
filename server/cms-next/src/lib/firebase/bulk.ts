import { doc, writeBatch } from "firebase/firestore";
import { db } from "@/lib/firebase/client";

/** Un `writeBatch` par tranche de 400 (limite Firestore : 500 écritures) — largement suffisant pour une sélection faite à la main. */
const CHUNK = 400;

async function inChunks(ids: string[], apply: (batch: ReturnType<typeof writeBatch>, id: string) => void) {
  for (let i = 0; i < ids.length; i += CHUNK) {
    const batch = writeBatch(db());
    for (const id of ids.slice(i, i + CHUNK)) apply(batch, id);
    await batch.commit();
  }
}

export const bulkUpdate = (collectionPath: string, ids: string[], data: Record<string, unknown>) =>
  inChunks(ids, (batch, id) => batch.update(doc(db(), collectionPath, id), data));

export const bulkDelete = (collectionPath: string, ids: string[]) =>
  inChunks(ids, (batch, id) => batch.delete(doc(db(), collectionPath, id)));
