/** Limite gratuite (décision du 22/09) : 3 évènements ET 3 promotions par fiche, tous documents confondus (passés et expirés compris). Un compte Premium n'en a aucune. */
export const FREE_QUOTA = 3;

export interface Item {
  id: string;
  /** `createTime` du document, posé par Firestore : un client ne peut pas le choisir (contrairement à son champ `createdAt`). */
  createTimeMs: number;
}

/**
 * Vrai si le document `id` est au-delà de `limit` parmi ceux de sa fiche : les plus anciens restent, ceux qui arrivent après
 * sont en trop. Égalité d'instant départagée par l'identifiant. Chaque déclencheur juge ainsi pour lui seul et tous aboutissent
 * au même résultat, même pour des créations simultanées : exactement `limit` documents survivent.
 * Un document introuvable (déjà supprimé, évènement rejoué) n'est pas jugé.
 */
export function exceedsQuota(items: Item[], id: string, limit: number = FREE_QUOTA): boolean {
  const ordered = [...items].sort((a, b) => a.createTimeMs - b.createTimeMs || (a.id < b.id ? -1 : 1));
  return ordered.findIndex((item) => item.id === id) >= limit;
}
