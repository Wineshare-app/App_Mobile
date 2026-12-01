// Règles Storage (storage.rules) : dossier personnel de l'utilisateur, médias des publications, messagerie, signalements,
// images du blog. Les pièces KYB et les images des fiches sont dans kyb.test.mjs. Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { doc, setDoc } from "firebase/firestore";
import { deleteObject, getBytes, getDownloadURL, listAll, ref, uploadBytes } from "firebase/storage";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;
const bytes = (n = 16) => new Uint8Array(n).fill(7);
const jpeg = { contentType: "image/jpeg" };
const MB = 1024 * 1024;

before(async () => {
  env = await testEnv({ storage: true });
  c = clients(env);
  await seed(env, async (ctx) => {
    await setDoc(doc(ctx.firestore(), "tchat/alice_bob"), { participants: ["alice", "bob"], type: "oneToOne" });
    const s = ctx.storage();
    await uploadBytes(ref(s, "users/alice/profileImage.jpg"), bytes(), jpeg);
    await uploadBytes(ref(s, "posts/alice/p1.jpg"), bytes(), jpeg);
    await uploadBytes(ref(s, "tchat/alice_bob/media/photo.jpg"), bytes(), jpeg);
    await uploadBytes(ref(s, "reports/post/existante.jpg"), bytes(), jpeg);
  });
});

after(async () => {
  await env?.cleanup();
});

const st = (uid) => c.st(uid);

describe("dossier personnel : users/{uid}/", () => {
  test("le titulaire envoie sa photo de profil, en obtient l'URL et la supprime", async () => {
    const r = ref(st("alice"), "users/alice/profileImage_new.jpg");
    await assertSucceeds(uploadBytes(r, bytes(), jpeg));
    await assertSucceeds(getDownloadURL(r));
    await assertSucceeds(deleteObject(r));
  });
  test("version compressée dans un sous-dossier", async () => {
    await assertSucceeds(uploadBytes(ref(st("alice"), "users/alice/compressed/profileImage.jpg"), bytes(), { contentType: "image/png" }));
  });
  test("image de 15 Mo acceptée, au-delà refusée", async () => {
    await assertSucceeds(uploadBytes(ref(st("alice"), "users/alice/grande.jpg"), bytes(15 * MB), jpeg));
    await assertFails(uploadBytes(ref(st("alice"), "users/alice/trop_grande.jpg"), bytes(15 * MB + 1), jpeg));
  });
  test("autre chose qu'une image : refusé", async () => {
    for (const contentType of ["application/pdf", "text/html", "video/mp4", "application/octet-stream"]) {
      await assertFails(uploadBytes(ref(st("alice"), "users/alice/fichier"), bytes(), { contentType }));
    }
  });
  test("un autre compte ne lit, ne remplace ni ne supprime rien dans ce dossier", async () => {
    const r = ref(st("bob"), "users/alice/profileImage.jpg");
    await assertFails(getDownloadURL(r));
    await assertFails(getBytes(r));
    await assertFails(uploadBytes(r, bytes(), jpeg));
    await assertFails(deleteObject(r));
    await assertFails(uploadBytes(ref(st("bob"), "users/alice/intrus.jpg"), bytes(), jpeg));
  });
  test("pas de liste, même de son propre dossier", async () => {
    await assertFails(listAll(ref(st("alice"), "users/alice")));
    await assertFails(listAll(ref(st("bob"), "users/alice")));
  });
  test("sans connexion : rien", async () => {
    await assertFails(getDownloadURL(ref(c.st(null), "users/alice/profileImage.jpg")));
    await assertFails(uploadBytes(ref(c.st(null), "users/anon/x.jpg"), bytes(), jpeg));
  });
});

describe("médias des publications : posts/{uid}/", () => {
  test("le titulaire envoie une photo, une vidéo et sa vignette", async () => {
    await assertSucceeds(uploadBytes(ref(st("alice"), "posts/alice/p2.jpg"), bytes(), jpeg));
    await assertSucceeds(uploadBytes(ref(st("alice"), "posts/alice/p3.mp4"), bytes(), { contentType: "video/mp4" }));
    await assertSucceeds(uploadBytes(ref(st("alice"), "posts/alice/p3_thumb.jpg"), bytes(), jpeg));
    await assertSucceeds(getDownloadURL(ref(st("alice"), "posts/alice/p2.jpg")));
    await assertSucceeds(deleteObject(ref(st("alice"), "posts/alice/p2.jpg")));
  });
  test("ni audio, ni PDF : refusé", async () => {
    await assertFails(uploadBytes(ref(st("alice"), "posts/alice/p4.m4a"), bytes(), { contentType: "audio/mp4" }));
    await assertFails(uploadBytes(ref(st("alice"), "posts/alice/p4.pdf"), bytes(), { contentType: "application/pdf" }));
  });
  test("un autre compte n'envoie, ne lit ni ne supprime dans le dossier d'alice", async () => {
    await assertFails(uploadBytes(ref(st("bob"), "posts/alice/p5.jpg"), bytes(), jpeg));
    await assertFails(getDownloadURL(ref(st("bob"), "posts/alice/p1.jpg")));
    await assertFails(deleteObject(ref(st("bob"), "posts/alice/p1.jpg")));
  });
});

describe("messagerie : tchat/{id}/", () => {
  test("un participant envoie une photo, une vidéo, un audio, et lit les médias", async () => {
    await assertSucceeds(uploadBytes(ref(st("bob"), "tchat/alice_bob/media/a.jpg"), bytes(), jpeg));
    await assertSucceeds(uploadBytes(ref(st("bob"), "tchat/alice_bob/media/b.mp4"), bytes(), { contentType: "video/mp4" }));
    await assertSucceeds(uploadBytes(ref(st("bob"), "tchat/alice_bob/media/c.m4a"), bytes(), { contentType: "audio/mp4" }));
    await assertSucceeds(getDownloadURL(ref(st("alice"), "tchat/alice_bob/media/photo.jpg")));
  });
  test("un participant n'envoie pas de PDF", async () => {
    await assertFails(uploadBytes(ref(st("bob"), "tchat/alice_bob/media/d.pdf"), bytes(), { contentType: "application/pdf" }));
  });
  test("un tiers ne lit ni n'envoie rien", async () => {
    await assertFails(getDownloadURL(ref(st("eve"), "tchat/alice_bob/media/photo.jpg")));
    await assertFails(uploadBytes(ref(st("eve"), "tchat/alice_bob/media/e.jpg"), bytes(), jpeg));
    await assertFails(deleteObject(ref(st("eve"), "tchat/alice_bob/media/photo.jpg")));
  });
  test("conversation inexistante : refusé", async () => {
    await assertFails(uploadBytes(ref(st("eve"), "tchat/eve_zoe/media/e.jpg"), bytes(), jpeg));
  });
});

describe("signalements : reports/{type}/", () => {
  test("un compte connecté dépose une pièce jointe et en obtient l'URL aussitôt", async () => {
    const r = ref(st("bob"), "reports/post/capture.jpg");
    await assertSucceeds(uploadBytes(r, bytes(), jpeg));
    await assertSucceeds(getDownloadURL(r));
    await assertSucceeds(uploadBytes(ref(st("bob"), "reports/post/piece.pdf"), bytes(), { contentType: "application/pdf" }));
  });
  test("un fichier déposé n'est ni remplacé ni supprimé", async () => {
    await assertFails(uploadBytes(ref(st("bob"), "reports/post/existante.jpg"), bytes(), jpeg));
    await assertFails(uploadBytes(ref(st("eve"), "reports/post/capture.jpg"), bytes(), jpeg));
    await assertFails(deleteObject(ref(st("bob"), "reports/post/capture.jpg")));
  });
  test("ni liste, ni type de fichier libre", async () => {
    await assertFails(listAll(ref(st("bob"), "reports/post")));
    await assertFails(uploadBytes(ref(st("bob"), "reports/post/page.html"), bytes(), { contentType: "text/html" }));
  });
  test("sans connexion : refusé", async () => {
    await assertFails(uploadBytes(ref(c.st(null), "reports/post/x.jpg"), bytes(), jpeg));
    await assertFails(getDownloadURL(ref(c.st(null), "reports/post/existante.jpg")));
  });
});

describe("tout autre chemin : serveur seul", () => {
  test("ni lecture ni écriture hors des dossiers prévus", async () => {
    await assertFails(uploadBytes(ref(st("alice"), "invoices/facture.pdf"), bytes(), { contentType: "application/pdf" }));
    await assertFails(uploadBytes(ref(st("alice"), "app_config/logo.jpg"), bytes(), jpeg));
    await assertFails(uploadBytes(ref(st("alice"), "racine.jpg"), bytes(), jpeg));
  });
});
