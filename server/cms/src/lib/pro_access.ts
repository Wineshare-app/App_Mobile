const KNOWN = new Set(["already-exists", "failed-precondition", "not-found", "invalid-argument"]);

/**
 * Message affiché après l'échec de `createProAccount`. Le serveur ne renvoie que le motif (e-mail déjà utilisé, fiche déjà rattachée,
 * fiche introuvable, e-mail invalide, mot de passe non renouvelable) : seuls ces codes laissent passer son texte.
 */
export function proAccessErrorMessage(error: unknown): string {
    const { code, message } = (error ?? {}) as { code?: unknown; message?: unknown };
    const short = typeof code === "string" ? code.replace("functions/", "") : "";
    if (short === "permission-denied") return "Cette action est réservée aux administrateurs.";
    if (short === "unauthenticated") return "Session expirée : reconnectez-vous au back-office.";
    if (KNOWN.has(short) && typeof message === "string") return message;
    return "L'opération n'a pas abouti. Réessayez.";
}

/**
 * Message que l'administrateur copie et transmet au professionnel. Libellés repris de l'app WineShare Pro :
 * lien « Connexion » de l'écran d'inscription (paquet Skeleton, `package.skeleton.auth.signin`), onglet « Paramètres »
 * (`app.tabs.settings`) › « Sécurité du compte » (`app.settings.account-security`) › « Mot de passe » (`package.settings.node.change-password.title`).
 */
export function proAccessMessage(email: string, password: string): string {
    return [
        "Votre accès à WineShare Pro",
        "",
        "Ouvrez l'application WineShare Pro et touchez « Connexion » (et non « Créer un compte »), puis saisissez :",
        `E-mail : ${email}`,
        `Mot de passe provisoire : ${password}`,
        "",
        "À votre première connexion, acceptez les conditions puis validez votre numéro de mobile par SMS.",
        "Changez ensuite votre mot de passe : Paramètres › Sécurité du compte › Mot de passe.",
    ].join("\n");
}

export const isPlausibleEmail = (value: string): boolean => /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim());

/** Valeurs à écrire : jamais `ownerUid`, posé par le serveur. Le formulaire le porte à `null` pour une fiche créée dans la session et l'effacerait au second « Save ». */
export function withoutOwnerUid<T extends { ownerUid?: unknown }>(values: T): Omit<T, "ownerUid"> {
    const { ownerUid: _owner, ...rest } = values;
    return rest;
}
