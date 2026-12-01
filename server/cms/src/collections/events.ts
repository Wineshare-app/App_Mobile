import { buildCollection } from "@firecms/core";
import { checkEvent, eventFromEstablishment } from "../lib/event_denorm.ts";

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

/**
 * events/{id} des fiches partenaires (`partner == true`). Un administrateur peut les rendre payants en points, ce qu'un pro ne peut pas
 * (règles : un évènement de pro est gratuit). Le quota gratuit ne s'applique pas aux fiches partenaires (déclencheur `onCreateLimitedContent`).
 */
export const partnerEventsCollection = buildCollection<PartnerEvent>({
    id: "partner_events",
    path: "events",
    name: "Évènements partenaires",
    singularName: "Évènement",
    icon: "event",
    group: "Partenaires",
    forceFilter: { partner: ["==", true] },
    initialSort: ["startAt", "desc"],
    permissions: { read: true, create: true, edit: true, delete: true },
    properties: {
        title: { name: "Titre", dataType: "string", validation: { required: true, max: 120 } },
        category: {
            name: "Catégorie", dataType: "string", validation: { required: true },
            enumValues: [
                { id: "degustation", label: "Dégustation" }, { id: "atelier", label: "Atelier" },
                { id: "soiree", label: "Soirée" }, { id: "salon", label: "Salon" },
            ],
        },
        description: { name: "Description", dataType: "string", multiline: true },
        image: {
            name: "Image", dataType: "string",
            storage: { storagePath: "events/{entityId}", acceptedFiles: ["image/*"], maxSize: 5 * 1024 * 1024, storeUrl: true },
        },
        establishmentId: {
            name: "Identifiant de la fiche", dataType: "string", validation: { required: true },
            description: "Identifiant du document de l'établissement (ex. le-barav). Nom, ville et adresse en sont recopiés à l'enregistrement.",
        },
        establishmentName: { name: "Établissement", dataType: "string", readOnly: true },
        city: { name: "Ville", dataType: "string", readOnly: true },
        address: { name: "Adresse", dataType: "string", readOnly: true },
        startAt: { name: "Début", dataType: "date", mode: "date_time", validation: { required: true } },
        endAt: { name: "Fin", dataType: "date", mode: "date_time" },
        capacity: { name: "Places", dataType: "number", validation: { required: true, integer: true, min: 1 } },
        registeredCount: { name: "Inscrits", dataType: "number", readOnly: true, defaultValue: 0 },
        free: { name: "Gratuit", dataType: "boolean", defaultValue: true, description: "Décoché : l'inscription coûte des points VIP." },
        vipCost: { name: "Coût en points VIP", dataType: "number", description: "Utilisé seulement si l'évènement n'est pas gratuit (au moins 1).", validation: { integer: true, min: 0 } },
        paidOnSite: { name: "Payant sur place", dataType: "boolean", description: "Coché : l'entrée se règle sur place, en euros (sans lien avec les points VIP). Jamais touché : rien n'est affiché dans l'app." },
        onSitePrice: { name: "Prix sur place (€ TTC)", dataType: "number", description: "Obligatoire et supérieur à 0 si l'évènement est payant sur place.", validation: { min: 0 } },
        registrationUrl: { name: "Lien de réservation", dataType: "string", description: "Facultatif : page d'inscription externe, en https://. L'inscription dans l'app reste possible.", validation: { max: 500 } },
        partner: { name: "Partenaire", dataType: "boolean", readOnly: true, defaultValue: true },
    },
    callbacks: {
        onPreSave: async ({ values, context }) => {
            const checked = checkEvent(values);
            if (checked.error !== null) throw new Error(checked.error);
            const id = String(values.establishmentId ?? "").trim();
            const est = id === "" || id.includes("/") ? undefined : await context.dataSource.fetchEntity({ path: "establishments", entityId: id });
            const place = eventFromEstablishment(est?.values);
            if (place === null) throw new Error(`Fiche « ${id} » introuvable : vérifiez l'identifiant de l'établissement.`);
            // `registeredCount` doit être un ENTIER dès la création : la règle d'inscription calcule `registeredCount + 1` et refuse un champ absent ou nul
            // (un champ en lecture seule laissé vide est écrit `null` par FireCMS).
            const registeredCount = typeof values.registeredCount === "number" ? values.registeredCount : 0;
            return { ...values, ...place, establishmentId: id, free: checked.free, vipCost: checked.vipCost, paidOnSite: checked.paidOnSite, onSitePrice: checked.onSitePrice, registrationUrl: checked.registrationUrl, partner: true, registeredCount };
        },
    },
});
