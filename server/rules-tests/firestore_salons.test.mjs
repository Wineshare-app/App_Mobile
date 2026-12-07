// Salons (firestore.rules) : tenus par l'administrateur, lus une fois publiés, identifiables dans une publication.
import { after, before, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { addDoc, collection, doc, getDoc, getDocs, query, serverTimestamp, setDoc, where } from "firebase/firestore";
import { testEnv } from "./helpers.mjs";

let env;
before(async () => {
  env = await testEnv();
  await env.withSecurityRulesDisabled(async (c) => {
    await setDoc(doc(c.firestore(), "salons/publie"), { name: "Salon", visible: true });
    await setDoc(doc(c.firestore(), "salons/brouillon"), { name: "Brouillon", visible: false });
  });
});
after(async () => env?.cleanup());

const db = (uid, claims) => env.authenticatedContext(uid, claims).firestore();

test("un salon publié se lit, un brouillon non", async () => {
  const guest = env.unauthenticatedContext().firestore();
  await assertSucceeds(getDocs(query(collection(guest, "salons"), where("visible", "==", true))));
  await assertFails(getDoc(doc(guest, "salons/brouillon")));
});

test("seul l'administrateur écrit un salon", async () => {
  await assertFails(setDoc(doc(db("anna"), "salons/x"), { name: "X", visible: true }));
  await assertSucceeds(setDoc(doc(db("admin", { admin: true }), "salons/x"), { name: "X", visible: true }));
});

const post = (extra) => ({
  authorId: "anna", author: { id: "anna", firstname: "Anna", lastname: "C", userProfileImage: null, badge: null },
  establishmentId: "", establishment: { id: "publie", name: "Salon", city: "Paris", lat: 48.5, lng: 2.5 },
  salonId: "publie", wineId: null, wineName: null, rating: 4.5, description: "Super",
  media: [{ type: "photo", url: "https://x/y.jpg", thumbnailUrl: null, hlsUrl: null }],
  createdAt: serverTimestamp(), likeCount: 0, replyCount: 0, shareCount: 0, status: "published", ...extra,
});

test("une publication identifie un salon existant à la place d'un établissement", async () => {
  const posts = collection(db("anna"), "posts");
  await assertSucceeds(addDoc(posts, post()));
  await assertFails(addDoc(posts, post({ salonId: "absent", establishment: { id: "absent", name: "?" } })));
  await assertFails(addDoc(posts, post({ establishmentId: "le-barav" })));
});
