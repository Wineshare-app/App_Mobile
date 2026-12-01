#!/usr/bin/env node
// Reprise des pros EXISTANTS avant le déploiement des règles KYB (spec KYB interne §7) : sans dossier `kyb/{uid}` APPROVED,
// un pro qui a déjà une fiche ne pourrait plus la modifier, ni sa carte, ses évènements ou ses promotions.
//
//   npm run kyb:backfill              # ESSAI À BLANC : liste ce qui serait créé, n'écrit rien
//   npm run kyb:backfill -- --apply   # crée les dossiers
//
// Pour chaque fiche `establishments` dont le propriétaire (`ownerUid`) est un compte `users/{uid}` de type « pro » SANS dossier :
// crée `kyb/{uid}` APPROVED, `migrated: true` (repris sans pièces), `reviewedBy: "reprise"`. Un dossier existant n'est JAMAIS
// remplacé (`create()` échoue s'il existe). Identifiants et projet : comme set-admin.mjs (GCLOUD_PROJECT ou wineshare-448aa) ;
// émulateur : FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 GCLOUD_PROJECT=demo-wineshare.
import { createRequire } from "node:module";

const admin = createRequire(new URL("../../functions/package.json", import.meta.url))("firebase-admin");
const flags = process.argv.slice(2);
const apply = flags.includes("--apply");
if (flags.some((f) => f !== "--apply")) {
    console.error("Usage : npm run kyb:backfill [-- --apply]");
    process.exit(2);
}

const projectId = process.env.GCLOUD_PROJECT ?? "wineshare-448aa";
admin.initializeApp({ projectId });
const db = admin.firestore();
const { FieldValue } = admin.firestore;

console.log(`${apply ? "ÉCRITURE" : "Essai à blanc"} sur ${projectId}${process.env.FIRESTORE_EMULATOR_HOST ? ` (émulateur ${process.env.FIRESTORE_EMULATOR_HOST})` : ""}`);

const establishments = await db.collection("establishments").get();
const seen = new Set();
let created = 0, skipped = 0;
for (const est of establishments.docs) {
    const uid = est.get("ownerUid");
    if (typeof uid !== "string" || uid === "" || seen.has(uid)) continue;
    seen.add(uid);
    const label = `${uid} (fiche ${est.id})`;
    const [user, kyb] = await Promise.all([db.doc(`users/${uid}`).get(), db.doc(`kyb/${uid}`).get()]);
    if (user.get("userType") !== "pro") { console.log(`  ignoré  ${label} : pas un compte pro`); skipped++; continue; }
    if (kyb.exists) { console.log(`  ignoré  ${label} : dossier déjà présent (${kyb.get("kybStatus")})`); skipped++; continue; }
    if (apply) {
        await db.doc(`kyb/${uid}`).create({
            lastName: user.get("lastname") ?? "",
            firstName: user.get("firstname") ?? "",
            companyName: est.get("name") ?? "",
            identityDocPath: null,
            kbisDocPath: null,
            license4DocPath: null,
            kybStatus: "APPROVED",
            rejectionReason: null,
            submittedAt: null,
            reviewedAt: FieldValue.serverTimestamp(),
            reviewedBy: "reprise",
            migrated: true,
        });
    }
    console.log(`  ${apply ? "créé   " : "à créer"} ${label}`);
    created++;
}
console.log(`${created} dossier(s) ${apply ? "créé(s)" : "à créer"}, ${skipped} ignoré(s), ${establishments.size} fiche(s) lue(s).${apply ? "" : " Relancer avec --apply pour écrire."}`);
