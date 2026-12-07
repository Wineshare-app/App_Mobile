import { normalizeName } from "./normalize";

export type KybStatus = "PENDING" | "APPROVED" | "REJECTED";
export type KybDocKey = "identity" | "kbis" | "license4";

/** Dossier `kyb/{uid}` tel que le CMS le lit. Les chemins Storage ne sont jamais des URL : aucun lien de téléchargement n'est stocké. */
export interface KybDossier {
  lastName?: string;
  firstName?: string;
  companyName?: string;
  identityDocPath?: string | null;
  kbisDocPath?: string | null;
  license4DocPath?: string | null;
  kybStatus?: KybStatus;
  rejectionReason?: string | null;
  submittedAt?: Date | null;
  reviewedAt?: Date | null;
  reviewedBy?: string | null;
  migrated?: boolean;
  /** Fiche que le professionnel demande à récupérer (« Récupérer mon établissement »), écrite par lui à la soumission. */
  claimEstablishmentId?: string | null;
  /** Résultat du rattachement, écrit par le serveur à la validation : la fiche est rattachée, déjà prise, ou introuvable. */
  claimResult?: KybClaimResult | null;
}

export type KybClaimResult = "ATTACHED" | "ALREADY_OWNED" | "NOT_FOUND";

/** Libellé du résultat du rattachement, pour l'administrateur ; `null` tant que le serveur n'a rien écrit. */
export function kybClaimResultLabel(result: unknown): string | null {
  switch (result) {
    case "ATTACHED": return "Fiche rattachée au professionnel.";
    case "ALREADY_OWNED": return "Fiche non rattachée : un autre compte la gérait déjà au moment de la validation.";
    case "NOT_FOUND": return "Fiche non rattachée : elle n'existe plus.";
    default: return null;
  }
}

/** Plafond du motif de refus : le même que celui des règles Firestore. */
export const REJECTION_REASON_MAX = 1000;

/** Statuts et libellés. */
export const KYB_STATUSES = [
  { id: "PENDING", label: "En attente", tone: "warning" },
  { id: "APPROVED", label: "Validé", tone: "success" },
  { id: "REJECTED", label: "Refusé", tone: "danger" },
] as const;

export const kybStatusLabel = (status: unknown): string => KYB_STATUSES.find((s) => s.id === status)?.label ?? "Inconnu";
export const kybStatusTone = (status: unknown): (typeof KYB_STATUSES)[number]["tone"] | "neutral" =>
  KYB_STATUSES.find((s) => s.id === status)?.tone ?? "neutral";

const KYB_DOCS = [
  { key: "identity", label: "Pièce d'identité", field: "identityDocPath" },
  { key: "kbis", label: "Extrait KBIS", field: "kbisDocPath" },
  { key: "license4", label: "Licence IV", field: "license4DocPath" },
] as const;

export interface KybDocument { key: KybDocKey; label: string; path: string | null }

/** Les trois pièces dans l'ordre d'affichage ; `path` est `null` quand la pièce n'a pas été fournie (licence, dossier repris). */
export function kybDocuments(dossier: Partial<Record<(typeof KYB_DOCS)[number]["field"], unknown>> | null | undefined): KybDocument[] {
  return KYB_DOCS.map(({ key, label, field }) => {
    const path = dossier?.[field];
    return { key, label, path: typeof path === "string" && path !== "" ? path : null };
  });
}

/**
 * Décision de l'administrateur → champs à écrire (`reviewedAt` et `reviewedBy` sont ajoutés par l'appelant). Accepter efface le motif ;
 * refuser exige un motif non vide, rogné, de 1000 caractères au plus (les règles Firestore refont la même vérification).
 */
export function kybDecision(approve: boolean, reason?: string | null): { error: string | null; update?: { kybStatus: KybStatus; rejectionReason: string | null } } {
  if (approve) return { error: null, update: { kybStatus: "APPROVED", rejectionReason: null } };
  const motif = (reason ?? "").trim();
  if (motif === "") return { error: "Le motif du refus est obligatoire : il sera communiqué au professionnel." };
  if (motif.length > REJECTION_REASON_MAX) return { error: `Le motif du refus ne doit pas dépasser ${REJECTION_REASON_MAX} caractères (${motif.length} saisis).` };
  return { error: null, update: { kybStatus: "REJECTED", rejectionReason: motif } };
}

const EXTENSIONS = new Map([["application/pdf", ".pdf"], ["image/jpeg", ".jpg"], ["image/png", ".png"]]);

/** Extension d'un type accepté par les règles Storage ; chaîne vide pour tout autre type. */
export const kybExtension = (contentType: string | null | undefined): string =>
  EXTENSIONS.get((contentType ?? "").split(";")[0]?.trim().toLowerCase() ?? "") ?? "";

const slug = (text: string): string =>
  normalizeName(text).replace(/œ/g, "oe").replace(/æ/g, "ae").replace(/ß/g, "ss").replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "");

/** Nom du fichier téléchargé : `<raison-sociale>-<pièce>.<ext>`, en minuscules, sans accents ni caractère spécial (60 caractères au plus pour la raison sociale). */
export function kybFileName(companyName: string | null | undefined, key: KybDocKey, contentType: string | null | undefined): string {
  const company = slug(companyName ?? "").slice(0, 60).replace(/-+$/, "");
  const doc = slug(KYB_DOCS.find((d) => d.key === key)?.label ?? key);
  return `${[company, doc].filter(Boolean).join("-")}${kybExtension(contentType)}`;
}
