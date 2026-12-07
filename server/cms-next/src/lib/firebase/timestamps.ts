import { Timestamp } from "firebase/firestore";

/**
 * Le SDK Firestore rend les dates en `Timestamp` (méthode `.toDate()`), jamais en `Date` natif. Nos types
 * (`Establishment.createdAt`, `PartnerEvent.startAt`, `KybDossier.submittedAt`…) les déclarent en `Date` pour
 * rester simples à afficher (`.toLocaleString(...)`) : on convertit donc une fois, ici, à la lecture.
 */
export function convertTimestamps<T>(value: T): T {
  if (value instanceof Timestamp) return value.toDate() as unknown as T;
  if (Array.isArray(value)) return value.map((v) => convertTimestamps(v)) as unknown as T;
  if (value !== null && typeof value === "object" && value.constructor === Object) {
    const out: Record<string, unknown> = {};
    for (const [k, v] of Object.entries(value as Record<string, unknown>)) out[k] = convertTimestamps(v);
    return out as T;
  }
  return value;
}
