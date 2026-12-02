const KNOWN = new Set(["already-exists", "failed-precondition", "not-found", "invalid-argument"]);

/**
 * Message affiché après l'échec de `createProAccount`. Le serveur ne renvoie que le motif (e-mail déjà utilisé, fiche déjà rattachée,
 * fiche introuvable, e-mail invalide, invitation impossible à renvoyer) : seuls ces codes laissent passer son texte.
 */
export function proAccessErrorMessage(error: unknown): string {
    const { code, message } = (error ?? {}) as { code?: unknown; message?: unknown };
    const short = typeof code === "string" ? code.replace("functions/", "") : "";
    if (short === "permission-denied") return "Cette action est réservée aux administrateurs.";
    if (short === "unauthenticated") return "Session expirée : reconnectez-vous au back-office.";
    if (KNOWN.has(short) && typeof message === "string") return message;
    return "L'opération n'a pas abouti. Réessayez.";
}

/** Texte affiché après l'appel : le professionnel reçoit son accès par e-mail, rien d'autre n'est à lui transmettre. */
export function proAccessStatus(email: string, emailSent: boolean, resend: boolean): { type: "success" | "warning"; message: string } {
    if (emailSent) return { type: "success", message: `${resend ? "Invitation renvoyée" : "Compte créé. Invitation envoyée"} à ${email}.` };
    return { type: "warning", message: `${resend ? "L'invitation" : "Le compte est créé, mais l'invitation"} n'a pas pu être envoyée à ${email}. Utilisez « Renvoyer l'invitation » pour réessayer.` };
}

export const isPlausibleEmail = (value: string): boolean => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim());

/** Valeurs à écrire : jamais `ownerUid`, posé par le serveur. Le formulaire le porte à `null` pour une fiche créée dans la session et l'effacerait au second « Save ». */
export function withoutOwnerUid<T extends { ownerUid?: unknown }>(values: T): Omit<T, "ownerUid"> {
    const { ownerUid: _owner, ...rest } = values;
    return rest;
}
