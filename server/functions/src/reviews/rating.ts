import { isValidTargetId } from "../stats/stats_keys";

/**
 * Note d'une publication en tant qu'avis (logique pure, testée par `rating.test.ts`) : la note d'expérience
 * (`establishmentRating`, entier 1 à 5), sinon la note de dégustation (`rating`, nombre fini dans ]0;5]), sinon null.
 * Même règle que `PostModel.reviewRating` côté commun.
 */
export function noteOf(post: unknown): number | null {
  const p = (post ?? {}) as Record<string, unknown>;
  const e = p.establishmentRating;
  if (typeof e === "number" && Number.isInteger(e) && e >= 1 && e <= 5) return e;
  const r = p.rating;
  return typeof r === "number" && Number.isFinite(r) && r > 0 && r <= 5 ? r : null;
}

/** Établissement dont la fiche liste cette publication (mêmes filtres que `PostRepository.fetchByEstablishment`), sinon null. */
export function placeOf(post: unknown): string | null {
  const p = (post ?? {}) as Record<string, unknown>;
  return p.status === "published" && isValidTargetId(p.establishmentId) ? p.establishmentId : null;
}

/** Établissements à recalculer après une écriture de post : aucun si ni le lieu ni la note ne changent (likes, commentaires, auteur, Mux…). */
export function targetsOf(before: unknown, after: unknown): string[] {
  const [bp, ap, bn, an] = [placeOf(before), placeOf(after), noteOf(before), noteOf(after)];
  if (bp === ap && bn === an) return [];
  return [...new Set([bp, ap])].filter((id): id is string => id !== null);
}

export interface RatingAggregate { rating: number; reviewsCount: number }

/** Moyenne arrondie à 0,1 (comme l'ancien `EstablishmentRepository.rate`) et nombre de notes ; 0 / 0 sans note. */
export function aggregateOf(notes: number[]): RatingAggregate {
  if (notes.length === 0) return { rating: 0, reviewsCount: 0 };
  const mean = notes.reduce((a, b) => a + b, 0) / notes.length;
  return { rating: Math.round(mean * 10) / 10, reviewsCount: notes.length };
}

/** Champ absent = 0 : une fiche sans publication notée n'est pas réécrite. */
export function sameAggregate(doc: { rating?: unknown; reviewsCount?: unknown }, agg: RatingAggregate): boolean {
  return (doc.rating ?? 0) === agg.rating && (doc.reviewsCount ?? 0) === agg.reviewsCount;
}
