import { buildCollection, type PropertiesOrBuilders } from "@firecms/core";
import { ESTABLISHMENT_TAGS, MAX_ESTABLISHMENT_TAGS } from "../lib/constants.ts";
import { normalizeName } from "../lib/normalize.ts";
import { withoutOwnerUid } from "../lib/pro_access.ts";
import { ProAccessView } from "./pro_access.tsx";
import { WineListImportView } from "./wine_list_import.tsx";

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
    createdAt?: Date;
    updatedAt?: Date;
}

const image = { acceptedFiles: ["image/*"], maxSize: 5 * 1024 * 1024, storeUrl: true };

/** `partnerDefault` : valeur proposée pour « Partenaire » à la création (vrai dans la vue des partenaires, faux dans la liste de toutes les fiches). */
const buildProperties = (partnerDefault: boolean): PropertiesOrBuilders<Establishment> => ({
    name: { name: "Nom", dataType: "string", validation: { required: true, max: 100 } },
    type: {
        name: "Type", dataType: "string",
        enumValues: [{ id: "bar", label: "Bar à vin" }, { id: "caviste", label: "Caviste" }],
    },
    description: { name: "Description", dataType: "string", multiline: true },
    tags: {
        name: "Tags", dataType: "array", validation: { max: MAX_ESTABLISHMENT_TAGS },
        description: `Au plus ${MAX_ESTABLISHMENT_TAGS}, parmi le catalogue de l'app.`,
        of: { dataType: "string", enumValues: ESTABLISHMENT_TAGS.map((t) => ({ id: t, label: t })) },
    },
    address: { name: "Adresse", dataType: "string" },
    postalCode: { name: "Code postal", dataType: "string" },
    city: { name: "Ville", dataType: "string" },
    region: { name: "Région", dataType: "string" },
    department: { name: "Département", dataType: "string" },
    country: { name: "Pays", dataType: "string", defaultValue: "France" },
    location: {
        name: "Position", dataType: "map", description: "Saisie à la main (pas de géocodage ici).",
        properties: {
            lat: { name: "Latitude", dataType: "number", validation: { required: true, min: -90, max: 90 } },
            lng: { name: "Longitude", dataType: "number", validation: { required: true, min: -180, max: 180 } },
        },
    },
    openUntil: { name: "Ouvert jusqu'à", dataType: "string", description: "Texte libre, ex. 22h." },
    contactEmail: { name: "E-mail de contact", dataType: "string", email: true },
    contactPhone: { name: "Téléphone de contact", dataType: "string" },
    images: {
        name: "Photos", dataType: "array",
        of: { dataType: "string", storage: { ...image, storagePath: "establishments/{entityId}/photos" } },
    },
    logoUrl: { name: "Logo", dataType: "string", storage: { ...image, storagePath: "establishments/{entityId}" } },
    visible: { name: "Visible dans l'app", dataType: "boolean", defaultValue: false, description: "Décoché : la fiche reste privée." },
    partner: { name: "Partenaire", dataType: "boolean", defaultValue: partnerDefault, description: "Active le badge partenaire et les évènements payants en points." },
    premium: { name: "Abonné Premium", dataType: "boolean", readOnly: true, description: "Posé par l'abonnement (RevenueCat), non modifiable ici." },
    founder: { name: "Fondateur", dataType: "boolean", readOnly: true, description: "Posé par l'achat de la formule Fondateur, à vie." },
    rating: { name: "Note moyenne", dataType: "number", readOnly: true },
    reviewsCount: { name: "Nombre d'avis", dataType: "number", readOnly: true },
    ownerUid: { name: "Propriétaire (uid)", dataType: "string", readOnly: true },
    nameNormalized: { name: "Nom normalisé", dataType: "string", readOnly: true, hideFromCollection: true },
    createdAt: { name: "Créée le", dataType: "date", mode: "date_time", autoValue: "on_create", readOnly: true },
    updatedAt: { name: "Modifiée le", dataType: "date", mode: "date_time", autoValue: "on_update", readOnly: true },
});

/** Colonnes des listes : les cinq qui distinguent pro / sans abonnement en tête, puis le reste dans l'ordre des propriétés. `propertiesOrder` masque ce qu'il ne cite pas ; `nameNormalized` reste masqué. */
const propertiesOrder: (keyof Establishment)[] = [
    "name", "premium", "founder", "partner", "visible",
    "type", "description", "tags", "address", "postalCode", "city", "region", "department", "country", "location", "openUntil",
    "contactEmail", "contactPhone", "images", "logoUrl", "rating", "reviewsCount", "ownerUid", "createdAt", "updatedAt",
];

/** `nameNormalized` suit `name` à chaque enregistrement (même contenu que l'app pro). `ownerUid` n'est jamais écrit d'ici : un formulaire périmé l'effacerait. */
const onPreSave = ({ values }: { values: Partial<Establishment> }) => ({ ...withoutOwnerUid(values), nameNormalized: normalizeName(String(values.name ?? "")) });

/** establishments/{id} avec `partner == true` : création, modification et suppression par un administrateur (règles). */
export const partnerEstablishmentsCollection = buildCollection<Establishment>({
    id: "partner_establishments",
    path: "establishments",
    name: "Établissements partenaires",
    singularName: "Établissement partenaire",
    icon: "wine_bar",
    group: "Partenaires",
    customId: "optional",
    forceFilter: { partner: ["==", true] },
    initialSort: ["name", "asc"],
    permissions: { read: true, create: true, edit: true, delete: true },
    entityViews: [{ key: "wine_list", name: "Carte des vins", Builder: WineListImportView }, { key: "pro_access", name: "Accès du professionnel", Builder: ProAccessView }],
    propertiesOrder,
    properties: buildProperties(true),
    callbacks: { onPreSave },
});

/** Toutes les fiches, pour activer `partner` sur une fiche créée par un pro ou masquer une fiche. Pas de création ni de suppression ici. */
export const allEstablishmentsCollection = buildCollection<Establishment>({
    id: "all_establishments",
    path: "establishments",
    name: "Tous les établissements",
    singularName: "Établissement",
    icon: "storefront",
    group: "Partenaires",
    initialSort: ["name", "asc"],
    permissions: { read: true, create: false, edit: true, delete: false },
    entityViews: [{ key: "wine_list", name: "Carte des vins", Builder: WineListImportView }, { key: "pro_access", name: "Accès du professionnel", Builder: ProAccessView }],
    propertiesOrder,
    properties: buildProperties(false),
    callbacks: { onPreSave },
});

/** Fiches des établissements abonnés (`premium == true`), pour les distinguer des fiches sans abonnement. Pas de création ni de suppression ici. */
export const premiumEstablishmentsCollection = buildCollection<Establishment>({
    id: "premium_establishments",
    path: "establishments",
    name: "Établissements Premium",
    singularName: "Établissement Premium",
    icon: "workspace_premium",
    group: "Partenaires",
    forceFilter: { premium: ["==", true] },
    initialSort: ["name", "asc"],
    permissions: { read: true, create: false, edit: true, delete: false },
    entityViews: [{ key: "wine_list", name: "Carte des vins", Builder: WineListImportView }, { key: "pro_access", name: "Accès du professionnel", Builder: ProAccessView }],
    propertiesOrder,
    properties: buildProperties(false),
    callbacks: { onPreSave },
});
