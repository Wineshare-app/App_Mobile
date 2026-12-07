/** salons/{id} : lu par l'app client, écrit par le back-office seul. */
export interface Salon {
  name: string;
  description?: string;
  image?: string | null;
  address?: string;
  city?: string;
  location?: { lat: number; lng: number };
  startAt?: Date;
  endAt?: Date;
  hours?: string;
  ticketUrl?: string | null;
  /** Euros ; 0 = gratuit, null = non renseigné. */
  price?: number | null;
  exhibitors?: string[];
  visible?: boolean;
}

export type SalonStatus = "upcoming" | "ongoing" | "past";

export const SALON_STATUS_LABELS: Record<SalonStatus, string> = { upcoming: "Prochainement", ongoing: "En cours", past: "Terminé" };

export const salonStatus = (s: Salon, now = new Date()): SalonStatus =>
  s.startAt && now < s.startAt ? "upcoming" : s.endAt && now > s.endAt ? "past" : "ongoing";

/** Motif qui empêche d'enregistrer, ou null. */
export function salonError(s: Salon): string | null {
  if (!s.name?.trim() || s.name.length > 120) return "Nom obligatoire, 120 caractères au plus.";
  const { lat, lng } = s.location ?? {};
  if (typeof lat !== "number" || typeof lng !== "number" || Math.abs(lat) > 90 || Math.abs(lng) > 180) return "Latitude et longitude obligatoires (position sur la carte).";
  if (!s.startAt || !s.endAt) return "Dates de début et de fin obligatoires.";
  if (s.endAt <= s.startAt) return "La fin doit suivre le début.";
  if (s.ticketUrl && !/^https:\/\/\S+$/.test(s.ticketUrl)) return "Le lien billetterie doit commencer par https://.";
  if (s.price != null && !(s.price >= 0)) return "Prix invalide.";
  return null;
}

/** Document écrit : champs nettoyés, une ligne par exposant. */
export const salonDocument = (s: Salon) => ({
  name: s.name.trim(),
  description: s.description?.trim() ?? "",
  image: s.image ?? null,
  address: s.address?.trim() ?? "",
  city: s.city?.trim() ?? "",
  location: s.location,
  startAt: s.startAt,
  endAt: s.endAt,
  hours: s.hours?.trim() ?? "",
  ticketUrl: s.ticketUrl?.trim() || null,
  price: s.price ?? null,
  exhibitors: (s.exhibitors ?? []).map((e) => e.trim()).filter(Boolean),
  visible: s.visible ?? false,
});
