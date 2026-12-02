import { buildCollection } from "@firecms/core";

type ProWaitlistEntry = {
    email: string;
    establishmentName: string;
    postalCode: string;
    city?: string;
    createdAt: Date;
};

/**
 * proWaitlist/{uid} (id = uid du pro) : pros dont l'établissement est hors des zones ouvertes (pour l'instant l'Île-de-France seule),
 * pré-inscrits depuis l'app pro. LECTURE SEULE : écrit par le pro lui-même (règles Firestore), à contacter à l'ouverture de sa région.
 */
export const proWaitlistCollection = buildCollection<ProWaitlistEntry>({
    id: "proWaitlist",
    path: "proWaitlist",
    name: "Pré-inscriptions pros",
    singularName: "Pré-inscription",
    icon: "pending_actions",
    group: "Utilisateurs",
    initialSort: ["createdAt", "desc"],
    permissions: { read: true, create: false, edit: false, delete: false },
    properties: {
        establishmentName: { name: "Établissement", dataType: "string", readOnly: true },
        postalCode: { name: "Code postal", dataType: "string", readOnly: true },
        city: { name: "Ville", dataType: "string", readOnly: true },
        email: { name: "E-mail", dataType: "string", email: true, readOnly: true },
        createdAt: { name: "Inscrit le", dataType: "date", mode: "date_time", readOnly: true },
    },
});
