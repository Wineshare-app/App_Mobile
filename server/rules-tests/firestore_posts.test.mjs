// Règles de création d'une publication (`posts`) et d'un commentaire (`posts/{id}/commentary`), firestore.rules.
// Les créations partent par l'API REST de l'émulateur, avec le jeton du compte : les apps (cloud_firestore natif) envoient les
// notes en double (4.0), ce que le SDK web ne sait pas faire (un nombre entier y part en entier). `dbl(4)` reproduit leur forme.
// Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { PROJECT_ID, testEnv } from "./helpers.mjs";

let env;
const HOST = process.env.FIRESTORE_EMULATOR_HOST ?? "127.0.0.1:8080";
const DOCS = `projects/${PROJECT_ID}/databases/(default)/documents`;

before(async () => {
  env = await testEnv();
});

after(async () => {
  await env?.cleanup();
});

// Jeton non signé, accepté par l'émulateur seul (même forme que celui de @firebase/rules-unit-testing).
const b64 = (o) => Buffer.from(JSON.stringify(o)).toString("base64url");
const token = (uid) => `${b64({ alg: "none", type: "JWT" })}.${b64({
  iss: `https://securetoken.google.com/${PROJECT_ID}`, aud: PROJECT_ID, iat: 0, exp: 3600, auth_time: 0, sub: uid, user_id: uid,
  firebase: { sign_in_provider: "custom", identities: {} },
})}.`;

// ───────────── Écriture typée (API REST) ─────────────

class Typed { constructor(value) { this.value = value; } } // valeur déjà au format REST
const dbl = (v) => new Typed({ doubleValue: v });
const ref = (path) => new Typed({ referenceValue: `${DOCS}/${path}` });
function typed(v) {
  if (v instanceof Typed) return v.value;
  if (v === null) return { nullValue: null };
  if (Array.isArray(v)) return { arrayValue: { values: v.map(typed) } };
  if (typeof v === "object") return { mapValue: { fields: fieldsOf(v) } };
  return typeof v === "string" ? { stringValue: v } : typeof v === "boolean" ? { booleanValue: v } : { integerValue: String(v) };
}
// Une clé à `undefined` est omise (essais « clé absente »).
const fieldsOf = (o) => Object.fromEntries(Object.entries(o).filter(([, v]) => v !== undefined).map(([k, v]) => [k, typed(v)]));

// Crée le document (précondition : absent) ; `timeField` reçoit l'horodatage serveur, comme FieldValue.serverTimestamp().
async function create(uid, path, data, timeField) {
  const res = await fetch(`http://${HOST}/v1/${DOCS}:commit`, {
    method: "POST",
    headers: { Authorization: `Bearer ${token(uid)}`, "Content-Type": "application/json" },
    body: JSON.stringify({ writes: [{
      update: { name: `${DOCS}/${path}`, fields: fieldsOf(data) },
      updateTransforms: [{ fieldPath: timeField, setToServerValue: "REQUEST_TIME" }],
      currentDocument: { exists: false },
    }] }),
  });
  if (res.status === 403) throw Object.assign(new Error("refusé par les règles"), { code: "permission-denied" });
  if (!res.ok) throw new Error(`HTTP ${res.status} ${(await res.text()).slice(0, 200)}`);
}

let n = 0;
const AUTHOR = "author", PRO = "pro";

// Forme écrite par PostRepository.create : PostModel.toJson() sans `id` ni `establishmentRating`, 14 clés, nulls compris.
const person = (uid, extra) => ({ id: uid, firstname: "Anna", lastname: "Clark", userProfileImage: null, badge: null, ...extra });
const photo = { type: "photo", url: "https://firebasestorage.googleapis.com/v0/b/x/o/posts%2Fa%2Fp.jpg?alt=media&token=t", thumbnailUrl: null, hlsUrl: null };
const video = { type: "video", url: "https://firebasestorage.googleapis.com/v0/b/x/o/posts%2Fa%2Fp.mp4?alt=media&token=t", thumbnailUrl: "https://firebasestorage.googleapis.com/v0/b/x/o/posts%2Fa%2Fp_thumb.jpg?alt=media&token=t", hlsUrl: null };
const est = { id: "est", name: "Le Barav", city: "Paris", lat: dbl(48.86), lng: dbl(2.36) };
const post = (extra) => create(AUTHOR, `posts/p${n++}`, {
  authorId: AUTHOR, establishmentId: "est", author: person(AUTHOR), establishment: est,
  wineId: null, wineName: null, rating: dbl(4), description: "Très bon moment.", media: [photo],
  likeCount: 0, replyCount: 0, shareCount: 0, status: "published", ...extra,
}, "createdAt");
const long = (size) => "a".repeat(size);
const url = (size) => "https://x/".padEnd(size, "a");

describe("publication : formes des apps", () => {
  const accepted = [
    ["photo, note 4.0, sans vin", {}],
    ["vidéo avec vignette, vin renseigné, photo de profil, note 5.0", {
      wineId: "wine", wineName: "Chablis", rating: dbl(5), media: [video],
      author: person(AUTHOR, { userProfileImage: { url: "https://x/a.jpg", compressedUrl: null } }),
    }],
    ["établissement sans coordonnées", { establishment: { ...est, city: "", lat: null, lng: null } }],
    ["vin saisi à la main (wineName sans wineId)", { wineName: "Cuvée du patron" }],
    ["compte sans prénom ni nom (chaînes vides), photo de profil à deux URL", {
      author: person(AUTHOR, { firstname: "", lastname: "", userProfileImage: { url: "https://x/a.jpg", compressedUrl: "https://x/a_small.jpg" } }),
    }],
    ["tous les plafonds atteints (noms de 500, id de 200, URL de 2000)", {
      establishmentId: long(200), establishment: { ...est, id: long(200), name: long(500), city: long(500) }, wineId: long(200), wineName: long(500),
      media: [{ ...video, url: url(2000), thumbnailUrl: url(2000) }],
      author: person(AUTHOR, { firstname: long(500), lastname: long(500), userProfileImage: { url: url(2000), compressedUrl: url(2000) } }),
    }],
    ["note 1.0", { rating: dbl(1) }],
    ["description de 2000 emoji (4000 unités UTF-16)", { description: "😀".repeat(2000) }],
    ["description de 2000 drapeaux (8000 unités UTF-16)", { description: "🇫🇷".repeat(2000) }],
    ["description de 20000 caractères", { description: "a".repeat(20000) }],
  ];
  for (const [label, extra] of accepted) {
    test(label, async () => {
      await assertSucceeds(post(extra));
    });
  }
});

describe("publication : refus", () => {
  const refused = [
    ["description de 20001 caractères", { description: "a".repeat(20001) }],
    ["description vide", { description: "" }],
    ["description null", { description: null }],
    ["sans description", { description: undefined }],
    ...[["0.0", dbl(0)], ["6.0", dbl(6)], ["5.5", dbl(5.5)], ["-1.0", dbl(-1)], ['"4"', "4"], ["null", null], ["absente", undefined]]
      .map(([label, rating]) => [`note ${label}`, { rating }]),
    ["clé en trop : establishmentRating 5", { establishmentRating: 5 }],
    ["clé en trop : establishmentRating null", { establishmentRating: null }],
    ["clé en trop : id", { id: "x" }],
    ["clé en trop : champ inventé", { pinned: true }],
    ["media vide", { media: [] }],
    ["deux médias", { media: [photo, video] }],
    ["media absent", { media: undefined }],
    ["media qui n'est pas une liste", { media: photo }],
    ["type de média inconnu", { media: [{ ...photo, type: "audio" }] }],
    ["média sans url", { media: [{ ...photo, url: null }] }],
    ["hlsUrl fourni par le client", { media: [{ ...video, hlsUrl: "https://stream.mux.com/x.m3u8" }] }],
    ["publication au nom d'un autre compte", { authorId: PRO, author: person(PRO) }],
    ["instantané d'auteur d'un autre compte (author.id)", { author: person(PRO) }],
    ["compteur de « j'aime » gonflé", { likeCount: 12 }],
    ["statut autre que published", { status: "draft" }],
  ];
  for (const [label, extra] of refused) {
    test(`${label} : refusé`, async () => {
      await assertFails(post(extra));
    });
  }
  test("sans connexion : refusé", async () => {
    const res = await fetch(`http://${HOST}/v1/${DOCS}:commit`, {
      method: "POST", headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ writes: [{ update: { name: `${DOCS}/posts/anon`, fields: fieldsOf({ authorId: "x", description: "x" }) } }] }),
    });
    if (res.status !== 403) throw new Error(`attendu 403, reçu ${res.status}`);
  });
});

// Publication illisible par PostModel.fromJson, ou champ démesuré (le document peut peser 1 Mo).
describe("publication : forme lisible par les apps", () => {
  const refused = [
    ["sans establishment", { establishment: undefined }],
    ["establishment null", { establishment: null }],
    ["establishment en chaîne de 900 000 caractères", { establishment: long(900_000) }],
    ["establishment sans name", { establishment: { ...est, name: undefined } }],
    ["establishment.name en map", { establishment: { ...est, name: { fr: "Le Barav" } } }],
    ["establishment.name de 501 caractères", { establishment: { ...est, name: long(501) } }],
    ["establishment sans id", { establishment: { ...est, id: undefined } }],
    ["establishment.id en liste", { establishment: { ...est, id: ["est"] } }],
    ["establishment.id de 201 caractères", { establishment: { ...est, id: long(201) } }],
    ["establishment.city en liste", { establishment: { ...est, city: ["Paris"] } }],
    ["establishment.city de 501 caractères", { establishment: { ...est, city: long(501) } }],
    ["establishment.lat en chaîne", { establishment: { ...est, lat: "48.86" } }],
    ["establishment.lng en chaîne", { establishment: { ...est, lng: "2.36" } }],
    ["establishment avec une clé en trop", { establishment: { ...est, ownerUid: PRO } }],
    ["sans establishmentId", { establishmentId: undefined }],
    ["establishmentId null", { establishmentId: null }],
    ["establishmentId en liste", { establishmentId: ["est"] }],
    ["establishmentId de 201 caractères", { establishmentId: long(201) }],
    ["wineId en map", { wineId: { id: "wine" } }],
    ["wineId de 201 caractères", { wineId: long(201) }],
    ["wineName entier", { wineName: 7 }],
    ["wineName de 501 caractères", { wineName: long(501) }],
    ["wineName de 900 000 caractères", { wineName: long(900_000) }],
    ["média avec une clé en trop", { media: [{ ...photo, muxAssetId: "x" }] }],
    ["url de média de 2001 caractères", { media: [{ ...photo, url: url(2001) }] }],
    ["thumbnailUrl entier", { media: [{ ...video, thumbnailUrl: 7 }] }],
    ["thumbnailUrl de 2001 caractères", { media: [{ ...video, thumbnailUrl: url(2001) }] }],
    ["auteur avec une clé en trop", { author: person(AUTHOR, { note: long(900_000) }) }],
    ["prénom entier", { author: person(AUTHOR, { firstname: 7 }) }],
    ["prénom de 501 caractères", { author: person(AUTHOR, { firstname: long(501) }) }],
    ["nom en liste", { author: person(AUTHOR, { lastname: ["Clark"] }) }],
    ["nom de 501 caractères", { author: person(AUTHOR, { lastname: long(501) }) }],
    ["badge entier", { author: person(AUTHOR, { badge: 7 }) }],
    ["badge de 101 caractères", { author: person(AUTHOR, { badge: long(101) }) }],
    ["photo de profil en chaîne", { author: person(AUTHOR, { userProfileImage: "https://x/a.jpg" }) }],
    ["photo de profil avec une clé en trop", { author: person(AUTHOR, { userProfileImage: { url: "https://x/a.jpg", compressedUrl: null, width: 10 } }) }],
    ["photo de profil : url entière", { author: person(AUTHOR, { userProfileImage: { url: 7, compressedUrl: null } }) }],
    ["photo de profil : url de 2001 caractères", { author: person(AUTHOR, { userProfileImage: { url: url(2001), compressedUrl: null } }) }],
    ["photo de profil : compressedUrl en liste", { author: person(AUTHOR, { userProfileImage: { url: null, compressedUrl: ["x"] } }) }],
    ["photo de profil : compressedUrl de 2001 caractères", { author: person(AUTHOR, { userProfileImage: { url: null, compressedUrl: url(2001) } }) }],
  ];
  for (const [label, extra] of refused) {
    test(`${label} : refusé`, async () => {
      await assertFails(post(extra));
    });
  }
});

// Forme écrite par CommentRepository.add : CommentModel.toJson() sans `id`, plus `senderRef` et `sendAt` serveur, 8 clés.
const comment = (uid, extra) => create(uid, `posts/p0/commentary/c${n++}`, {
  sender: person(uid), commentary: "Merci !", note: null, likedBy: [], likeCount: 0, metadata: null, senderRef: ref(`users/${uid}`), ...extra,
}, "sendAt");
const replyTo = { commentId: "c", name: "Margot Dupont" };

describe("commentaire : formes des apps", () => {
  test("commentaire sans note", async () => {
    await assertSucceeds(comment(AUTHOR));
  });
  test("commentaire noté 4.0", async () => {
    await assertSucceeds(comment(AUTHOR, { note: dbl(4) }));
  });
  test("notes 1.0 et 5.0", async () => {
    await assertSucceeds(comment(AUTHOR, { note: dbl(1) }));
    await assertSucceeds(comment(AUTHOR, { note: dbl(5) }));
  });
  test("réponse à un commentaire", async () => {
    await assertSucceeds(comment(AUTHOR, { metadata: { replyTo } }));
  });
  test("réponse d'un pro, au nom de sa fiche", async () => {
    await assertSucceeds(comment(PRO, { sender: person(PRO, { firstname: "Le Barav", lastname: "", userProfileImage: { url: "https://x/logo.jpg", compressedUrl: null } }) }));
  });
  test("réponse à un commentaire au nom le plus long (prénom et nom de 500, soit 1001)", async () => {
    await assertSucceeds(comment(AUTHOR, { metadata: { replyTo: { commentId: long(200), name: long(1001) } } }));
  });
  test("commentaire de 20000 caractères", async () => {
    await assertSucceeds(comment(AUTHOR, { commentary: "a".repeat(20000) }));
  });
});

describe("commentaire : refus", () => {
  const refused = [
    ["commentaire de 20001 caractères", { commentary: "a".repeat(20001) }],
    ["commentaire vide", { commentary: "" }],
    ["commentaire null", { commentary: null }],
    ["likeCount gonflé", { likeCount: 3 }],
    ["likedBy rempli", { likedBy: [PRO] }],
    ["likedBy qui n'est pas une liste", { likedBy: {} }],
    ...[["0.0", dbl(0)], ["0.5", dbl(0.5)], ["6.0", dbl(6)], ['"4"', "4"]].map(([label, note]) => [`note ${label}`, { note }]),
    ["metadata vide", { metadata: {} }],
    ["metadata avec une clé en trop", { metadata: { replyTo, pinned: true } }],
    ["replyTo avec une clé en trop", { metadata: { replyTo: { ...replyTo, uid: PRO } } }],
    ["replyTo qui n'est pas une map", { metadata: { replyTo: "c" } }],
    ["replyTo vide", { metadata: { replyTo: {} } }],
    ["replyTo sans commentId", { metadata: { replyTo: { name: "Margot Dupont" } } }],
    ["replyTo sans name", { metadata: { replyTo: { commentId: "c" } } }],
    ["replyTo.commentId en map", { metadata: { replyTo: { ...replyTo, commentId: { id: "c" } } } }],
    ["replyTo.commentId de 201 caractères", { metadata: { replyTo: { ...replyTo, commentId: long(201) } } }],
    ["replyTo.name en liste", { metadata: { replyTo: { ...replyTo, name: ["Margot"] } } }],
    ["replyTo.name de 1002 caractères", { metadata: { replyTo: { ...replyTo, name: long(1002) } } }],
    ["expéditeur avec une clé en trop", { sender: person(AUTHOR, { note: long(900_000) }) }],
    ["expéditeur : prénom de 501 caractères", { sender: person(AUTHOR, { firstname: long(501) }) }],
    ["expéditeur : photo de profil en chaîne", { sender: person(AUTHOR, { userProfileImage: "https://x/a.jpg" }) }],
    ["senderRef d'un autre compte", { senderRef: ref(`users/${PRO}`) }],
    ["senderRef en chaîne", { senderRef: `users/${AUTHOR}` }],
    ["sans senderRef", { senderRef: undefined }],
    ["commentaire au nom d'un autre compte", { sender: person(PRO), senderRef: ref(`users/${PRO}`) }],
    ["instantané d'expéditeur d'un autre compte (sender.id)", { sender: person(PRO) }],
    ["clé en trop : editedAt", { editedAt: null }],
    ["clé en trop : id", { id: "c" }],
  ];
  for (const [label, extra] of refused) {
    test(`${label} : refusé`, async () => {
      await assertFails(comment(AUTHOR, extra));
    });
  }
});
