// Suggestions d'établissement et publication sans établissement (firestore.rules).
import { after, before, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { addDoc, collection, deleteDoc, doc, getDocs, serverTimestamp, setDoc, updateDoc } from "firebase/firestore";
import { testEnv } from "./helpers.mjs";

let env;
before(async () => {
  env = await testEnv();
  await env.withSecurityRulesDisabled(async (c) => {
    await setDoc(doc(c.firestore(), "establishmentSuggestions/s1"), { name: "Chez Paul", userId: "anna", status: "pending", createdAt: new Date() });
  });
});
after(async () => env?.cleanup());

const db = (uid, claims) => env.authenticatedContext(uid, claims).firestore();
const sug = (extra) => ({ name: "Chez Paul", city: "Lyon", address: "1 rue X", type: "caviste", note: "Très bon", userId: "anna", status: "pending", createdAt: serverTimestamp(), ...extra });

test("un compte connecté suggère un établissement, à son nom, en attente", async () => {
  const col = collection(db("anna"), "establishmentSuggestions");
  await assertSucceeds(addDoc(col, sug()));
  await assertSucceeds(addDoc(col, sug({ city: null, address: null, note: null })));
});

test("une suggestion invalide est refusée : invité, au nom d'un autre, déjà traitée, nom trop court, champ inventé", async () => {
  await assertFails(addDoc(collection(env.unauthenticatedContext().firestore(), "establishmentSuggestions"), sug()));
  const col = collection(db("anna"), "establishmentSuggestions");
  await assertFails(addDoc(col, sug({ userId: "bob" })));
  await assertFails(addDoc(col, sug({ status: "done" })));
  await assertFails(addDoc(col, sug({ name: "x" })));
  await assertFails(addDoc(col, sug({ name: "x".repeat(201) })));
  await assertFails(addDoc(col, sug({ vip: true })));
  await assertFails(addDoc(col, sug({ type: "casino" })));
  await assertFails(addDoc(col, sug({ createdAt: new Date("2020-01-01") })));
});

test("seul l'administrateur lit, traite (statut seul) et supprime les suggestions", async () => {
  await assertFails(getDocs(collection(db("anna"), "establishmentSuggestions")));
  await assertFails(deleteDoc(doc(db("anna"), "establishmentSuggestions/s1")));
  await assertFails(updateDoc(doc(db("anna"), "establishmentSuggestions/s1"), { status: "done" }));
  const admin = db("admin", { admin: true });
  await assertSucceeds(getDocs(collection(admin, "establishmentSuggestions")));
  await assertFails(updateDoc(doc(admin, "establishmentSuggestions/s1"), { name: "Autre" }));
  await assertSucceeds(updateDoc(doc(admin, "establishmentSuggestions/s1"), { status: "done" }));
  await assertSucceeds(deleteDoc(doc(admin, "establishmentSuggestions/s1")));
});

const post = (extra) => ({
  authorId: "anna", author: { id: "anna", firstname: "Anna", lastname: "C", userProfileImage: null, badge: null },
  establishmentId: "", establishment: { id: "", name: "Chez moi", city: null, lat: null, lng: null },
  wineId: null, wineName: "Château X", rating: 4, description: "Super",
  media: [{ type: "photo", url: "https://x/y.jpg", thumbnailUrl: null, hlsUrl: null }],
  createdAt: serverTimestamp(), likeCount: 0, replyCount: 0, shareCount: 0, status: "published", ...extra,
});

test("une publication sans établissement (ni salon) est acceptée, avec ou sans nom de lieu", async () => {
  const posts = collection(db("anna"), "posts");
  await assertSucceeds(addDoc(posts, post()));
  await assertSucceeds(addDoc(posts, post({ establishment: { id: "", name: "", city: null, lat: null, lng: null } })));
});

test("une dégustation à la maison : sans lieu ni position, caviste d'achat facultatif", async () => {
  const posts = collection(db("anna"), "posts");
  const home = { atHome: true, establishment: { id: "", name: "", city: null, lat: null, lng: null } };
  await assertSucceeds(addDoc(posts, post(home)));
  await assertSucceeds(addDoc(posts, post({ ...home, boughtAt: { id: "cave1", name: "Cave des Abbesses", city: "Paris", lat: null, lng: null } })));
  // Aucune position ni lieu enregistrés à la maison.
  await assertFails(addDoc(posts, post({ atHome: true, establishment: { id: "", name: "", city: null, lat: 48.8, lng: 2.3 } })));
  await assertFails(addDoc(posts, post({ atHome: true, establishmentId: "est1", establishment: { id: "est1", name: "Bar", city: null, lat: null, lng: null } })));
  // Un caviste d'achat sans « à la maison » est refusé.
  await assertFails(addDoc(posts, post({ boughtAt: { id: "cave1", name: "Cave", city: null, lat: null, lng: null } })));
  await assertFails(addDoc(posts, post({ atHome: "oui" })));
});
