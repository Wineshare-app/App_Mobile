import { buildCollection } from "@firecms/core";

export interface UserAccount {
    email?: string;
    firstname?: string;
    lastname?: string;
    pseudo?: string;
    userType?: string;
    createdAt?: Date;
    userData?: Record<string, number | string | undefined>;
}

/**
 * users/{uid} en LECTURE SEULE. Ni téléphone ni date de naissance (minimisation) ; la suppression ou le blocage d'un compte passent
 * par des fonctions serveur (`deleteAccount` n'est ouverte qu'au titulaire), pas par ce back-office.
 */
export const usersCollection = buildCollection<UserAccount>({
    id: "users",
    path: "users",
    name: "Comptes",
    singularName: "Compte",
    icon: "group",
    group: "Utilisateurs",
    initialSort: ["createdAt", "desc"],
    permissions: { read: true, create: false, edit: false, delete: false },
    properties: {
        email: { name: "E-mail", dataType: "string", email: true },
        firstname: { name: "Prénom", dataType: "string" },
        lastname: { name: "Nom", dataType: "string" },
        pseudo: { name: "Pseudo", dataType: "string" },
        userType: {
            name: "Type de compte", dataType: "string",
            enumValues: [{ id: "client", label: "Utilisateur" }, { id: "pro", label: "Professionnel" }],
        },
        createdAt: { name: "Inscrit le", dataType: "date", mode: "date_time" },
        userData: {
            name: "Activité", dataType: "map",
            properties: {
                city: { name: "Ville", dataType: "string" },
                vipPoints: { name: "Points VIP", dataType: "number" },
                postCount: { name: "Publications", dataType: "number" },
                wineCount: { name: "Vins dégustés", dataType: "number" },
                establishmentCount: { name: "Établissements visités", dataType: "number" },
                friendCount: { name: "Amis", dataType: "number" },
                followerCount: { name: "Abonnés", dataType: "number" },
                followingCount: { name: "Abonnements", dataType: "number" },
            },
        },
    },
});
