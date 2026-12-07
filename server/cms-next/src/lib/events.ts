export interface PartnerEvent {
  title: string;
  category: string;
  description?: string;
  image?: string;
  establishmentId: string;
  establishmentName?: string;
  city?: string;
  address?: string;
  startAt: Date;
  endAt?: Date;
  capacity: number;
  registeredCount?: number;
  free?: boolean;
  vipCost?: number;
  paidOnSite?: boolean | null;
  onSitePrice?: number | null;
  registrationUrl?: string | null;
  partner?: boolean;
}

export const EVENT_CATEGORIES = [
  { id: "degustation", label: "Dégustation" },
  { id: "atelier", label: "Atelier" },
  { id: "soiree", label: "Soirée" },
  { id: "salon", label: "Salon" },
];

/** `<input type="datetime-local">` ↔ `Date`, en heure locale (pas UTC, sinon la saisie déciderait d'elle-même du fuseau). */
export const toDateTimeInput = (d: Date | null | undefined): string => {
  if (!d) return "";
  const pad = (n: number) => String(n).padStart(2, "0");
  return `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}T${pad(d.getHours())}:${pad(d.getMinutes())}`;
};
export const fromDateTimeInput = (v: string): Date | undefined => (v ? new Date(v) : undefined);
