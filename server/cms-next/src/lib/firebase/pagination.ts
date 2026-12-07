"use client";

import { useCallback, useEffect, useRef, useState } from "react";
import {
  type DocumentData, type QueryDocumentSnapshot, type WhereFilterOp,
  collection, endAt, getDocs, limit, orderBy, query, startAfter, startAt, where,
} from "firebase/firestore";
import { db } from "@/lib/firebase/client";
import { convertTimestamps } from "@/lib/firebase/timestamps";
import type { WithId } from "@/lib/firebase/hooks";

export interface EqFilter { field: string; op: WhereFilterOp; value: unknown }

export interface PaginatedOptions {
  collectionPath: string;
  pageSize?: number;
  filter?: EqFilter;
  orderByField: string;
  orderDirection?: "asc" | "desc";
  /** Champ sur lequel porte la recherche (préfixe, respecte la casse du champ : utiliser un champ déjà normalisé si besoin d'ignorer la casse). */
  searchField?: string;
  /** Terme de recherche, déjà rogné ; vide = pas de recherche, tri normal par `orderByField`. */
  searchTerm?: string;
}

/**
 * Pagination côté serveur (curseurs Firestore), un chargement par page — pas d'écoute temps réel sur les listes
 * (les fiches, elles, restent en direct). Pendant une recherche, le tri passe sur `searchField` (requête de préfixe
 * `>= terme` et `<= terme + ''`) : Firestore ne sait pas chercher une sous-chaîne, seulement un préfixe.
 */
export function usePaginatedCollection<T>({ collectionPath, pageSize = 25, filter, orderByField, orderDirection = "asc", searchField, searchTerm = "" }: PaginatedOptions) {
  const [rows, setRows] = useState<(T & WithId)[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<Error | null>(null);
  const [pageIndex, setPageIndex] = useState(0);
  const [hasNextPage, setHasNextPage] = useState(false);
  const cursors = useRef<(QueryDocumentSnapshot<DocumentData> | null)[]>([null]);

  const searching = searchTerm.trim() !== "";
  const effectiveOrderField = searching && searchField ? searchField : orderByField;
  const effectiveDirection = searching ? "asc" : orderDirection;
  const filterValueKey = String(filter?.value);

  // Nouveau tri, nouveau filtre ou nouvelle recherche : on repart de la première page.
  useEffect(() => {
    cursors.current = [null];
    setPageIndex(0);
  }, [collectionPath, filter?.field, filter?.op, filterValueKey, effectiveOrderField, effectiveDirection, searchTerm]);

  useEffect(() => {
    let alive = true;
    setLoading(true);
    setError(null);
    const constraints = [
      ...(filter ? [where(filter.field, filter.op, filter.value)] : []),
      orderBy(effectiveOrderField, effectiveDirection),
      ...(searching ? [startAt(searchTerm), endAt(`${searchTerm}`)] : []),
      ...(cursors.current[pageIndex] ? [startAfter(cursors.current[pageIndex]!)] : []),
      limit(pageSize + 1),
    ];
    getDocs(query(collection(db(), collectionPath), ...constraints))
      .then((snap) => {
        if (!alive) return;
        const hasNext = snap.docs.length > pageSize;
        const page = snap.docs.slice(0, pageSize);
        cursors.current[pageIndex + 1] = page[page.length - 1] ?? null;
        setRows(page.map((d) => ({ ...convertTimestamps(d.data()), id: d.id }) as T & WithId));
        setHasNextPage(hasNext);
        setLoading(false);
      })
      .catch((e) => {
        if (!alive) return;
        setError(e instanceof Error ? e : new Error(String(e)));
        setLoading(false);
      });
    return () => { alive = false; };
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [collectionPath, filter?.field, filter?.op, filterValueKey, effectiveOrderField, effectiveDirection, searchTerm, pageIndex, pageSize]);

  /** Toutes les lignes correspondant au même filtre/recherche (plafonné à 5000), pour l'export — ignore la pagination affichée. */
  const exportAll = useCallback(async (): Promise<(T & WithId)[]> => {
    const constraints = [
      ...(filter ? [where(filter.field, filter.op, filter.value)] : []),
      orderBy(effectiveOrderField, effectiveDirection),
      ...(searching ? [startAt(searchTerm), endAt(`${searchTerm}`)] : []),
      limit(5000),
    ];
    const snap = await getDocs(query(collection(db(), collectionPath), ...constraints));
    return snap.docs.map((d) => ({ ...convertTimestamps(d.data()), id: d.id }) as T & WithId);
  }, [collectionPath, filter, effectiveOrderField, effectiveDirection, searching, searchTerm]);

  return {
    rows, loading, error, exportAll,
    pageIndex, hasNextPage, hasPrevPage: pageIndex > 0,
    nextPage: () => hasNextPage && setPageIndex((i) => i + 1),
    prevPage: () => pageIndex > 0 && setPageIndex((i) => i - 1),
  };
}
