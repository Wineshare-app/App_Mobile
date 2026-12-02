import { buildCollection } from "@firecms/core";
import { KYB_STATUSES, type KybDossier } from "../lib/kyb.ts";
import { KybReviewView } from "./kyb_review.tsx";

/**
 * kyb/{uid} (id du document = uid du professionnel) en LECTURE SEULE dans les formulaires : la décision passe par l'onglet « Examen », qui n'écrit
 * que `kybStatus`, `rejectionReason`, `reviewedAt` et `reviewedBy` (les règles Firestore refusent tout autre champ à un administrateur).
 * Les chemins Storage ne sont pas des propriétés : aucun aperçu par URL, les pièces se lisent avec l'identité de l'administrateur.
 */
export const kybCollection = buildCollection<KybDossier>({
    id: "kyb",
    path: "kyb",
    name: "Dossiers KYB",
    singularName: "Dossier KYB",
    icon: "verified_user",
    group: "Utilisateurs",
    initialSort: ["submittedAt", "desc"],
    permissions: { read: true, create: false, edit: false, delete: false },
    entityViews: [{ key: "review", name: "Examen", Builder: KybReviewView }],
    defaultSelectedView: "review",
    properties: {
        companyName: { name: "Raison sociale", dataType: "string", readOnly: true },
        lastName: { name: "Nom", dataType: "string", readOnly: true },
        firstName: { name: "Prénom", dataType: "string", readOnly: true },
        kybStatus: {
            name: "Statut", dataType: "string", readOnly: true,
            enumValues: KYB_STATUSES.map(({ id, label, color }) => ({ id, label, color })),
        },
        rejectionReason: { name: "Motif du refus", dataType: "string", multiline: true, readOnly: true },
        submittedAt: { name: "Soumis le", dataType: "date", mode: "date_time", readOnly: true },
        reviewedAt: { name: "Examiné le", dataType: "date", mode: "date_time", readOnly: true },
        reviewedBy: { name: "Examiné par", dataType: "string", readOnly: true },
        migrated: { name: "Repris sans pièces", dataType: "boolean", readOnly: true },
        claimEstablishmentId: { name: "Fiche à récupérer (id)", dataType: "string", readOnly: true },
        claimResult: {
            name: "Rattachement de la fiche", dataType: "string", readOnly: true,
            enumValues: [
                { id: "ATTACHED", label: "Rattachée", color: "greenLight" },
                { id: "ALREADY_OWNED", label: "Déjà gérée", color: "redLight" },
                { id: "NOT_FOUND", label: "Introuvable", color: "redLight" },
            ],
        },
    },
});
