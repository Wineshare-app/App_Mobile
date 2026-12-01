#!/usr/bin/env node
// Donne (ou retire avec --revoke) le droit d'administrateur du back-office à un compte Firebase Auth EXISTANT :
// claim personnalisé `admin: true`, lu par le CMS et par les règles Firestore / Storage (`isAdmin()`).
//
//   npm run set-admin -- prenom.nom@exemple.fr            # donner
//   npm run set-admin -- prenom.nom@exemple.fr --revoke   # retirer
//
// Identifiants : ceux de votre compte Google (`gcloud auth application-default login`, puis une fois
// `gcloud auth application-default set-quota-project wineshare-448aa` : sans projet de quota, l'API répond 403) ou GOOGLE_APPLICATION_CREDENTIALS.
// Émulateur : FIREBASE_AUTH_EMULATOR_HOST=127.0.0.1:9099 (rien n'est alors écrit en production).
// Le compte doit se reconnecter au CMS pour que le claim soit pris en compte (le CMS rafraîchit le jeton à la connexion).
import { createRequire } from "node:module";

const admin = createRequire(new URL("../../functions/package.json", import.meta.url))("firebase-admin");
const [email, ...flags] = process.argv.slice(2);
const revoke = flags.includes("--revoke");

if (!email || email.startsWith("-") || flags.some((f) => f !== "--revoke")) {
    console.error("Usage : npm run set-admin -- <e-mail> [--revoke]");
    process.exit(2);
}

admin.initializeApp({ projectId: process.env.GCLOUD_PROJECT ?? "wineshare-448aa" });
const auth = admin.auth();
try {
    const user = await auth.getUserByEmail(email);
    const claims = { ...(user.customClaims ?? {}) };
    if (revoke) delete claims.admin; else claims.admin = true;
    await auth.setCustomUserClaims(user.uid, claims);
    console.log(`${revoke ? "Droit d'administrateur retiré à" : "Droit d'administrateur donné à"} ${email} (uid ${user.uid}).`);
    console.log("Le compte doit se reconnecter au back-office.");
} catch (e) {
    console.error(e.code === "auth/user-not-found" ? `Aucun compte Firebase Auth pour ${email} : créez-le d'abord (console Firebase, Authentication).` : e);
    process.exit(1);
}
