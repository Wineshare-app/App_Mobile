/** Ce que l'app lit d'une fiche pour afficher un évènement (denormalisé sur l'évènement). */
export interface EventPlace { establishmentName: string; city: string; address: string }

const text = (v: unknown): string => (typeof v === "string" ? v.trim() : "");

/** Nom, ville et adresse recopiés de la fiche ; `null` si la fiche n'existe pas ou n'a pas de nom (l'enregistrement est alors refusé). */
export function eventFromEstablishment(est: Record<string, unknown> | null | undefined): EventPlace | null {
    const name = text(est?.name);
    if (name === "") return null;
    return { establishmentName: name, city: text(est?.city), address: text(est?.address) };
}

function isHttpsLink(v: string): boolean {
    try { const u = new URL(v); return v.startsWith("https://") && v.length <= 500 && !/\s/.test(v) && u.protocol === "https:" && u.hostname !== ""; } catch { return false; }
}

export interface EventDraft { startAt?: Date | null; endAt?: Date | null; free?: boolean | null; vipCost?: number | null; paidOnSite?: boolean | null; onSitePrice?: number | null; registrationUrl?: string | null }

/**
 * Cohérence d'un évènement avant enregistrement. L'app lit `free == false && vipCost > 0` comme « payant en points » (`EventModel.costsPoints`) :
 * un évènement gratuit est ramené à 0 point, un payant doit en coûter au moins 1 (entier).
 */
export function checkEvent(e: EventDraft): { error: string | null; free: boolean; vipCost: number; paidOnSite: boolean | null; onSitePrice: number | null; registrationUrl: string | null } {
    const free = e.free !== false;
    const vipCost = free ? 0 : (e.vipCost ?? 0);
    // Prix payé sur place (R08) : `null` = case jamais touchée (rien d'affiché dans l'app) ; le prix n'existe que si payant.
    const paidOnSite = typeof e.paidOnSite === "boolean" ? e.paidOnSite : null;
    const onSitePrice = paidOnSite === true && typeof e.onSitePrice === "number" ? e.onSitePrice : null;
    // Lien d'inscription externe, facultatif : vide = absent ; sinon https avec hôte, sans espace, 500 caractères au plus (comme les règles et l'app).
    const raw: unknown = e.registrationUrl;
    const registrationUrl = typeof raw === "string" && raw.trim() !== "" ? raw.trim() : null;
    const out = { free, vipCost, paidOnSite, onSitePrice, registrationUrl };
    if ((raw != null && typeof raw !== "string") || (registrationUrl !== null && !isHttpsLink(registrationUrl))) return { error: "Le lien d'inscription doit commencer par https:// et faire 500 caractères au plus.", ...out };
    if (e.startAt == null) return { error: "La date de début est obligatoire.", ...out };
    if (e.endAt != null && e.endAt.getTime() <= e.startAt.getTime()) return { error: "La fin doit être après le début.", ...out };
    if (!free && !(Number.isInteger(vipCost) && vipCost >= 1)) return { error: "Un évènement payant doit coûter au moins 1 point (nombre entier).", ...out };
    if (paidOnSite === true && !(onSitePrice !== null && onSitePrice > 0)) return { error: "Un évènement payant sur place doit avoir un prix supérieur à 0 €.", ...out };
    return { error: null, ...out };
}
