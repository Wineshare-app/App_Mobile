// Note d'expérience d'une publication (posts.establishmentRating) et agrégat de l'établissement (rating, reviewsCount), calculé
// par le serveur seul (firestore.rules). Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { doc, serverTimestamp, setDoc, updateDoc } from "firebase/firestore";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

const post = (extra = {}) => ({
  authorId: "author", author: { id: "author", firstname: "A", lastname: "B" }, establishmentId: "est", status: "published",
  rating: 3, description: "Super", likeCount: 0, replyCount: 0, shareCount: 0, createdAt: new Date(), ...extra,
});

before(async () => {
  env = await testEnv();
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, "kyb/owner"), { kybStatus: "APPROVED", reviewedBy: "admin", reviewedAt: new Date() });
    await setDoc(doc(db, "establishments/est"), { name: "Fiche", ownerUid: "owner", partner: false, rating: 4, reviewsCount: 2, description: "d", createdAt: new Date(), updatedAt: new Date() });
    await setDoc(doc(db, "establishments/est/reviews/author"), { uid: "author", note: 4 });
    for (const id of ["a", "b", "c", "d", "e"]) await setDoc(doc(db, "posts", id), post());
  });
});

after(async () => {
  await env?.cleanup();
});

const p = (uid, id) => doc(c.fs(uid), "posts", id);
const est = (uid, claims) => doc(c.fs(uid, claims), "establishments", "est");

describe("note d'expérience posée par l'auteur", () => {
  test("l'auteur écrit 4, puis corrige en 5", async () => {
    await assertSucceeds(updateDoc(p("author", "a"), { establishmentRating: 4 }));
    await assertSucceeds(updateDoc(p("author", "a"), { establishmentRating: 5 }));
  });
  test("un autre compte écrit 4 : refusé", async () => {
    await assertFails(updateDoc(p("other", "b"), { establishmentRating: 4 }));
  });
  for (const v of [0, 6, 3.5, "4", null]) {
    test(`l'auteur écrit ${JSON.stringify(v)} : refusé`, async () => {
      await assertFails(updateDoc(p("author", "c"), { establishmentRating: v }));
    });
  }
  test("establishmentRating avec description ou rating dans la même écriture : refusé", async () => {
    await assertFails(updateDoc(p("author", "d"), { establishmentRating: 4, description: "Autre" }));
    await assertFails(updateDoc(p("author", "d"), { establishmentRating: 4, rating: 2 }));
  });
});

describe("création : establishmentRating hors de la forme de PostRepository.create", () => {
  const base = (extra = {}) => ({
    ...post({ createdAt: serverTimestamp() }), establishment: { id: "est", name: "Fiche", city: "", lat: null, lng: null },
    media: [{ type: "photo", url: "https://x/p.jpg", thumbnailUrl: null, hlsUrl: null }], ...extra,
  });
  test("création avec establishmentRating 3 ou null : refusé", async () => {
    await assertFails(setDoc(p("author", "new-1"), base({ establishmentRating: 3 })));
    await assertFails(setDoc(p("author", "new-2"), base({ establishmentRating: null })));
  });
  test("création sans la clé", async () => {
    await assertSucceeds(setDoc(p("author", "new-3"), base()));
  });
});

describe("agrégat de l'établissement : jamais écrit par un client", () => {
  test("un client n'écrit ni rating ni reviewsCount", async () => {
    await assertFails(updateDoc(est("other"), { rating: 5 }));
    await assertFails(updateDoc(est("other"), { reviewsCount: 3 }));
    await assertFails(updateDoc(est("author"), { rating: 4.5, reviewsCount: 3 }));
  });
  test("le propriétaire n'écrit pas rating", async () => {
    await assertFails(updateDoc(est("owner"), { rating: 5, updatedAt: serverTimestamp() }));
  });
  test("anciens avis : ni création ni modification de reviews/{moi}", async () => {
    await assertFails(setDoc(doc(c.fs("author"), "establishments", "est", "reviews", "author"), { uid: "author", note: 5, postId: "a", createdAt: serverTimestamp() }));
    await assertFails(updateDoc(doc(c.fs("author"), "establishments", "est", "reviews", "author"), { note: 5 }));
  });
});

describe("écritures permises à côté", () => {
  test("le propriétaire (dossier KYB validé) modifie la description de sa fiche", async () => {
    await assertSucceeds(updateDoc(est("owner"), { description: "Nouvelle", updatedAt: serverTimestamp() }));
  });
  test("l'administrateur passe la fiche en partenaire", async () => {
    await assertSucceeds(updateDoc(est("admin", { admin: true }), { partner: true }));
  });
  test("l'auteur modifie description et rating de sa publication", async () => {
    await assertSucceeds(updateDoc(p("author", "e"), { description: "Mieux", rating: 4 }));
  });
});
