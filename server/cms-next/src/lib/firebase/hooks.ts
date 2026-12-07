"use client";

import { useEffect, useState } from "react";
import { type DocumentData, type Query, onSnapshot, type DocumentReference } from "firebase/firestore";
import { convertTimestamps } from "@/lib/firebase/timestamps";

export interface WithId { id: string }

/**
 * Écoute une requête Firestore en temps réel ; `undefined` tant que le premier instantané n'est pas arrivé.
 * Prend une requête non typée (`Query<DocumentData>`) : nos requêtes sont construites avec `collection()`/`query()` nus
 * (jamais `withConverter`), donc toujours `Query<DocumentData>` — `T` ne sert qu'à typer la donnée reçue.
 */
export function useCollectionData<T>(query: Query<DocumentData> | null): { data: (T & WithId)[] | undefined; error: Error | null } {
  const [data, setData] = useState<(T & WithId)[] | undefined>(undefined);
  const [error, setError] = useState<Error | null>(null);

  useEffect(() => {
    if (!query) return;
    setData(undefined);
    setError(null);
    return onSnapshot(
      query,
      (snap) => setData(snap.docs.map((d) => ({ ...convertTimestamps(d.data()), id: d.id }) as T & WithId)),
      (err) => setError(err),
    );
  }, [query]);

  return { data, error };
}

/** Écoute un document Firestore ; `null` s'il n'existe pas, `undefined` tant que le premier instantané n'est pas arrivé. */
export function useDocumentData<T>(ref: DocumentReference<DocumentData> | null): { data: (T & WithId) | null | undefined; error: Error | null } {
  const [data, setData] = useState<(T & WithId) | null | undefined>(undefined);
  const [error, setError] = useState<Error | null>(null);

  useEffect(() => {
    if (!ref) return;
    setData(undefined);
    setError(null);
    return onSnapshot(
      ref,
      (snap) => setData(snap.exists() ? ({ ...convertTimestamps(snap.data()), id: snap.id } as T & WithId) : null),
      (err) => setError(err),
    );
  }, [ref]);

  return { data, error };
}
