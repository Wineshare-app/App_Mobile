export interface UserAccount {
  email?: string;
  firstname?: string;
  lastname?: string;
  pseudo?: string;
  userType?: string;
  createdAt?: Date;
  /** Écrits par l'app (client/pro) au premier plan / arrière-plan : `online` seul n'a de sens que `lastOnline` absent. */
  online?: boolean;
  lastOnline?: Date;
  userData?: {
    city?: string;
    vipPoints?: number;
    postCount?: number;
    wineCount?: number;
    establishmentCount?: number;
    friendCount?: number;
    followerCount?: number;
    followingCount?: number;
  };
}

/** « En ligne » si l'app l'a signalé sans être repassée en arrière-plan depuis ; sinon la dernière mise en arrière-plan connue, sinon jamais. */
export function presenceLabel(user: Pick<UserAccount, "online" | "lastOnline">): string {
  if (user.online) return "En ligne";
  if (user.lastOnline) return `Vu le ${user.lastOnline.toLocaleString("fr-FR")}`;
  return "—";
}
