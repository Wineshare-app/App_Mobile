/** Seul le claim booléen `admin: true` (posé par `scripts/set-admin.mjs`) ouvre le back-office ; les règles Firestore et Storage testent la même chose. */
export const isAdminClaims = (claims: Record<string, unknown> | null | undefined): boolean => claims?.admin === true;
