import { normalizeName } from "@/lib/normalize";

export interface Establishment {
  name: string;
  type?: string;
  description?: string;
  tags?: string[];
  address?: string;
  postalCode?: string;
  city?: string;
  region?: string;
  department?: string;
  country?: string;
  location?: { lat: number; lng: number };
  openUntil?: string;
  contactEmail?: string;
  contactPhone?: string;
  images?: string[];
  logoUrl?: string;
  visible?: boolean;
  partner?: boolean;
  premium?: boolean;
  founder?: boolean;
  rating?: number;
  reviewsCount?: number;
  ownerUid?: string;
  nameNormalized?: string;
}

export const ESTABLISHMENT_TYPES = [
  { id: "bar", label: "Bar à vin" },
  { id: "caviste", label: "Caviste" },
];

/** `nameNormalized` suit `name` à chaque enregistrement (même contenu que l'app pro). `ownerUid` n'est jamais écrit d'ici : un formulaire périmé l'effacerait. */
export function prepareEstablishmentSave<T extends { name?: string; ownerUid?: unknown }>(values: T): Omit<T, "ownerUid"> & { nameNormalized: string } {
  const { ownerUid: _owner, ...rest } = values;
  return { ...rest, nameNormalized: normalizeName(String(values.name ?? "")) };
}
