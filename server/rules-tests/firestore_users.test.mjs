// Règles de users/{uid} (firestore.rules) : profil, compteurs, champs calculés par le serveur, prénom, nom et pseudo,
// métadonnées du compte, réservations. Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { deleteDoc, doc, getDoc, increment, serverTimestamp, setDoc, Timestamp, updateDoc, writeBatch } from "firebase/firestore";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;
const user = (uid, of = uid) => doc(c.fs(uid), "users", of);

// Noms écrits avant les règles actuelles, hors norme : balise, 150 caractères, balise.
const OLD = { firstname: "<b>Old</b>", lastname: "x".repeat(150), pseudo: "<i>old</i>", pseudoLower: "<i>old</i>" };
const profileOf = (uid, extra) => ({ id: uid, email: `${uid}@example.test`, userType: "client", createdAt: new Date(), userData: { vipPoints: 0 }, ...extra });

before(async () => {
  env = await testEnv();
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "users/anna"), profileOf("anna", { firstname: "Anna", lastname: "Clark" }));
    await setDoc(doc(db, "users/pro"), profileOf("pro", { userType: "pro" }));
    await setDoc(doc(db, "users/old"), profileOf("old", OLD));
    await setDoc(doc(db, "users/rich"), profileOf("rich", {
      userData: { vipPoints: 100, badgeXp: 40, establishmentCount: 1, postCount: 3, wineCount: 2, followingCount: 1, friendCount: 0, followerCount: 5 },
    }));
    await setDoc(doc(db, "users/buyer"), profileOf("buyer", { userData: { vipPoints: 100 } }));
    await setDoc(doc(db, "users/star"), profileOf("star", { userData: { vipPoints: 0, followerCount: 0, friendCount: 0 } }));
    await setDoc(doc(db, "users/fan"), profileOf("fan"));
    await setDoc(doc(db, "friendships/fan_star"), { participants: ["fan", "star"], from: "fan", to: "star", status: "pending", sentAt: new Date() });
    await setDoc(doc(db, "events/paid"), { establishmentId: "e1", title: "Gala", capacity: 10, free: false, vipCost: 30, registeredCount: 0 });
    await setDoc(doc(db, "events/paid2"), { establishmentId: "e1", title: "Gala 2", capacity: 10, free: false, vipCost: 30, registeredCount: 0 });
  });
});

after(async () => {
  await env?.cleanup();
});

// UserController.createNewUserDocument (skeleton) : prénom et nom présents à la seule connexion Apple.
const created = (uid, extra) => ({
  id: uid, email: `${uid}@example.test`, credentialAppleClientID: null, phone: null, userType: "client",
  cguAccepted: true, cguAcceptedDate: Timestamp.now(), profilCompleted: false, createdAt: Timestamp.now(), ...extra,
});
// UserRepository.updateProfile : les trois noms sont réécrits à chaque enregistrement du profil.
const profile = (extra) => ({ firstname: "Anna", lastname: "Clark", pseudo: null, pseudoLower: null, birthdate: null, "userData.city": "Paris", "userData.bio": null, ...extra });

describe("users : lecture et suppression", () => {
  test("le titulaire lit son document", async () => {
    await assertSucceeds(getDoc(user("anna")));
  });
  test("sans connexion, aucun profil n'est lisible", async () => {
    await assertFails(getDoc(doc(c.fs(null), "users", "anna")));
  });
  test("personne ne supprime un compte depuis un client, pas même le titulaire", async () => {
    await assertFails(deleteDoc(user("anna")));
    await assertFails(deleteDoc(user("pro", "anna")));
  });
});

describe("users : création", () => {
  test("inscription par e-mail ou Google (ni prénom ni nom)", async () => {
    await assertSucceeds(setDoc(user("neo"), created("neo")));
  });
  test("connexion Apple (prénom et nom du compte Apple)", async () => {
    await assertSucceeds(setDoc(user("apple"), created("apple", { credentialAppleClientID: "001234.abc.5678", firstname: "Camille", lastname: "Martin-Dupré" })));
  });
  test("connexion Apple, prénom et nom vides", async () => {
    await assertSucceeds(setDoc(user("discret"), created("discret", { credentialAppleClientID: "004321.def.8765", firstname: "", lastname: "" })));
  });
  test("document né de la première publication (set fusionné de userData seul)", async () => {
    await assertSucceeds(setDoc(user("ghost"), { userData: { postCount: increment(1) } }, { merge: true }));
  });
  test("création du document d'un autre compte refusée", async () => {
    await assertFails(setDoc(user("mal", "victime"), created("victime")));
  });
  test("création sans connexion refusée", async () => {
    await assertFails(setDoc(doc(c.fs(null), "users", "anon"), created("anon")));
  });
  test("champs calculés par le serveur refusés à la création : badgeXp, establishmentCount", async () => {
    await assertFails(setDoc(user("mal"), created("mal", { userData: { badgeXp: 0 } })));
    await assertFails(setDoc(user("mal"), created("mal", { userData: { badgeXp: 500 } })));
    await assertFails(setDoc(user("mal"), created("mal", { userData: { establishmentCount: 1 } })));
  });
  test("compteurs à zéro ou presque à la création : vipPoints, followerCount, postCount…", async () => {
    await assertFails(setDoc(user("mal"), created("mal", { userData: { vipPoints: 1000 } })));
    await assertFails(setDoc(user("mal"), created("mal", { userData: { followerCount: 1 } })));
    for (const f of ["postCount", "wineCount", "followingCount", "friendCount"]) {
      await assertFails(setDoc(user("mal"), created("mal", { userData: { [f]: 2 } })));
      await assertFails(setDoc(user("mal"), created("mal", { userData: { [f]: -1 } })));
    }
  });
});

// Ce qu'aucun des trois noms n'accepte, à la création comme à la mise à jour : ces champs partent dans les e-mails.
const HTML = '</h1><a href="https://evil.example/reset">Votre compte est bloqué : cliquez ici</a>';
const REFUSED = [
  ["balise et lien", HTML],
  ["chevron ouvrant seul", "Anna <"],
  ["chevron fermant seul", "Anna >"],
  ["balise sur une deuxième ligne", "Anna\n<img src=x>"],
  ["balise coupée par un saut de ligne", "<a\nhref=x>Anna</a>"],
  ["balise après un retour chariot", "Anna\r\n<b>"],
  ["101 caractères", "a".repeat(101)],
  ["liste contenant une balise", ["<b>Anna</b>"]],
  ["map", { html: "<b>Anna</b>" }],
  ["entier", 7],
];
const FIELDS = ["firstname", "lastname", "pseudo"];

describe("users : prénom, nom et pseudo à la création", () => {
  for (const field of FIELDS) {
    for (const [label, value] of REFUSED) {
      test(`création, ${field} : ${label}`, async () => {
        await assertFails(setDoc(user("mal"), created("mal", { [field]: value })));
      });
    }
  }
});

describe("users : mise à jour par le titulaire", () => {
  test("profil enregistré sans pseudo (updateProfile)", async () => {
    await assertSucceeds(updateDoc(user("anna"), profile()));
  });
  test("profil enregistré avec un pseudo, réservé dans la même transaction", async () => {
    const fs = c.fs("anna");
    await assertSucceeds(writeBatch(fs)
      .set(doc(fs, "pseudos", "chk.anna"), { uid: "anna" })
      .update(doc(fs, "users", "anna"), profile({ pseudo: "Chk.Anna", pseudoLower: "chk.anna" }))
      .commit());
  });
  test("prénom composé, apostrophe, accents, esperluette et guillemets", async () => {
    await assertSucceeds(updateDoc(user("anna"), profile({ firstname: "Jean-François d'Ô", lastname: 'N\'Diaye & "Zoé"', pseudo: "Chk.Anna", pseudoLower: "chk.anna" })));
  });
  test("prénom et nom de 100 caractères", async () => {
    await assertSucceeds(updateDoc(user("anna"), { firstname: "a".repeat(100), lastname: "b".repeat(100) }));
  });
  test("contact du compte pro (updateContactName), puis vidé", async () => {
    await assertSucceeds(updateDoc(user("pro"), { firstname: "Paul", lastname: "Durand" }));
    await assertSucceeds(updateDoc(user("pro"), { firstname: "", lastname: "" }));
  });
  test("pseudo du compte pro = nom de sa fiche (syncChatDisplayName)", async () => {
    await assertSucceeds(updateDoc(user("pro"), { pseudo: "Le Barav' à vins & Cie" }));
  });
  test("document sans createdAt complété à la connexion Apple (createNewUserDocument)", async () => {
    await assertSucceeds(updateDoc(user("ghost"), {
      id: "ghost", email: "ghost@example.test", phone: null, firstname: "Léa", lastname: "Roux", credentialAppleClientID: "009876.ghi.1234",
      cguAccepted: true, cguAcceptedDate: Timestamp.now(), profilCompleted: false,
    }));
  });
  for (const field of FIELDS) {
    for (const [label, value] of REFUSED) {
      test(`mise à jour, ${field} : ${label}`, async () => {
        await assertFails(updateDoc(user("anna"), { [field]: value }));
      });
    }
  }
  test("un autre compte n'écrit pas le prénom d'anna", async () => {
    await assertFails(updateDoc(user("pro", "anna"), { firstname: "Paul" }));
  });
  test("sans connexion, aucune mise à jour", async () => {
    await assertFails(updateDoc(doc(c.fs(null), "users", "anna"), { "userData.city": "Lyon" }));
  });
});

describe("users : compte dont les noms antérieurs sont hors norme", () => {
  test("il modifie sa ville", async () => {
    await assertSucceeds(updateDoc(user("old"), { "userData.city": "Lyon" }));
  });
  test("il se met en ligne (setOnline)", async () => {
    await assertSucceeds(updateDoc(user("old"), { online: true, lastOnline: null }));
  });
  test("il enregistre son profil, noms réécrits à l'identique (updateProfile)", async () => {
    await assertSucceeds(updateDoc(user("old"), profile({ ...OLD, "userData.bio": "Amateur de bourgogne" })));
  });
  test("il ne remplace pas son prénom par une autre balise, ni ne rallonge son nom", async () => {
    await assertFails(updateDoc(user("old"), { firstname: "<b>New</b>" }));
    await assertFails(updateDoc(user("old"), { lastname: "x".repeat(151) }));
  });
  test("il corrige son prénom seul (nom et pseudo restent tels quels)", async () => {
    await assertSucceeds(updateDoc(user("old"), { firstname: "Old" }));
  });
});

describe("users : champs protégés", () => {
  test("badgeXp et establishmentCount : calculés par le serveur, jamais modifiés par le titulaire", async () => {
    await assertFails(updateDoc(user("rich"), { "userData.badgeXp": 9999 }));
    await assertFails(updateDoc(user("rich"), { "userData.badgeXp": 0 }));
    await assertFails(updateDoc(user("rich"), { "userData.establishmentCount": 5 }));
    await assertFails(updateDoc(user("rich"), { "userData.establishmentCount": 0 }));
  });
  test("vipPoints ne monte jamais par une écriture du titulaire", async () => {
    await assertFails(updateDoc(user("rich"), { "userData.vipPoints": 101 }));
    await assertFails(updateDoc(user("rich"), { "userData.vipPoints": increment(1000) }));
  });
  test("le type de compte, une fois posé, ne change plus", async () => {
    await assertFails(updateDoc(user("anna"), { userType: "pro" }));
    await assertFails(updateDoc(user("pro"), { userType: "client" }));
  });
  test("followerCount ne bouge pas sur son propre document", async () => {
    await assertFails(updateDoc(user("rich"), { "userData.followerCount": 6 }));
    await assertFails(updateDoc(user("rich"), { "userData.followerCount": 4 }));
  });
  test("les autres compteurs bougent d'au plus 1 par écriture", async () => {
    await assertSucceeds(updateDoc(user("rich"), { "userData.postCount": increment(1) }));
    await assertSucceeds(updateDoc(user("rich"), { "userData.wineCount": increment(-1) }));
    for (const f of ["postCount", "wineCount", "followingCount", "friendCount"]) {
      await assertFails(updateDoc(user("rich"), { [`userData.${f}`]: increment(2) }));
    }
  });
});

describe("users : compteurs écrits par un autre compte", () => {
  test("suivre : followerCount +1 avec l'arête followers/{moi} créée dans la même écriture", async () => {
    const fs = c.fs("fan");
    await assertSucceeds(writeBatch(fs)
      .set(doc(fs, "users", "star", "followers", "fan"), { createdAt: Timestamp.now() })
      .update(doc(fs, "users", "star"), { "userData.followerCount": increment(1) })
      .commit());
  });
  test("followerCount +1 sans arête : refusé", async () => {
    await assertFails(updateDoc(user("anna", "star"), { "userData.followerCount": increment(1) }));
  });
  test("ne plus suivre : followerCount -1 avec l'arête supprimée dans la même écriture", async () => {
    const fs = c.fs("fan");
    await assertSucceeds(writeBatch(fs)
      .delete(doc(fs, "users", "star", "followers", "fan"))
      .update(doc(fs, "users", "star"), { "userData.followerCount": increment(-1) })
      .commit());
  });
  test("accepter une demande d'ami : friendCount +1 avec l'amitié acceptée dans la même écriture", async () => {
    const fs = c.fs("star");
    await assertSucceeds(writeBatch(fs)
      .update(doc(fs, "friendships", "fan_star"), { status: "accepted", acceptedAt: Timestamp.now() })
      .update(doc(fs, "users", "fan"), { "userData.friendCount": increment(1) })
      .commit());
  });
  test("friendCount +1 sans amitié : refusé", async () => {
    await assertFails(updateDoc(user("anna", "pro"), { "userData.friendCount": increment(1) }));
  });
  test("aucun autre champ du document d'autrui", async () => {
    await assertFails(updateDoc(user("anna", "star"), { firstname: "Paul" }));
    await assertFails(updateDoc(user("anna", "star"), { "userData.vipPoints": 50 }));
    await assertFails(updateDoc(user("anna", "star"), { "userData.postCount": increment(1) }));
  });
});

describe("users : métadonnées du compte", () => {
  test("le titulaire crée et met à jour ses documents security et metadata", async () => {
    await assertSucceeds(setDoc(doc(c.fs("anna"), "users/anna/metadata/security"), { lastPasswordChange: Timestamp.now() }));
    await assertSucceeds(setDoc(doc(c.fs("anna"), "users/anna/metadata/metadata"), { blockedUsers: [] }));
    await assertSucceeds(updateDoc(doc(c.fs("anna"), "users/anna/metadata/metadata"), { blockedUsers: ["pro"] }));
    await assertSucceeds(getDoc(doc(c.fs("anna"), "users/anna/metadata/metadata")));
  });
  test("notifications : créé vide seulement", async () => {
    await assertFails(setDoc(doc(c.fs("anna"), "users/anna/metadata/notifications"), { token: "x" }));
    await assertSucceeds(setDoc(doc(c.fs("anna"), "users/anna/metadata/notifications"), {}));
  });
  test("aucun autre document de métadonnées", async () => {
    await assertFails(setDoc(doc(c.fs("anna"), "users/anna/metadata/autre"), { a: 1 }));
  });
  test("un autre compte ne lit ni n'écrit les métadonnées d'anna", async () => {
    await assertFails(getDoc(doc(c.fs("pro"), "users/anna/metadata/metadata")));
    await assertFails(setDoc(doc(c.fs("pro"), "users/anna/metadata/security"), { a: 1 }));
  });
});

describe("users : réservation d'un évènement payant en points", () => {
  test("réservation au coût de l'évènement, solde débité d'autant dans la même écriture", async () => {
    const fs = c.fs("buyer");
    await assertSucceeds(writeBatch(fs)
      .set(doc(fs, "users", "buyer", "reservations", "paid"), { eventId: "paid", vipCost: 30, createdAt: serverTimestamp() })
      .update(doc(fs, "users", "buyer"), { "userData.vipPoints": 70 })
      .commit());
  });
  test("coût déclaré différent de celui de l'évènement : refusé", async () => {
    const fs = c.fs("buyer");
    await assertFails(writeBatch(fs)
      .set(doc(fs, "users", "buyer", "reservations", "paid2"), { eventId: "paid2", vipCost: 0, createdAt: serverTimestamp() })
      .commit());
  });
  test("solde non débité du coût : refusé", async () => {
    const fs = c.fs("buyer");
    await assertFails(writeBatch(fs)
      .set(doc(fs, "users", "buyer", "reservations", "paid2"), { eventId: "paid2", vipCost: 30, createdAt: serverTimestamp() })
      .update(doc(fs, "users", "buyer"), { "userData.vipPoints": 60 })
      .commit());
  });
  test("réservation pour un autre compte : refusée", async () => {
    await assertFails(setDoc(doc(c.fs("anna"), "users", "buyer", "reservations", "paid2"), { eventId: "paid2", vipCost: 30, createdAt: serverTimestamp() }));
  });
});
