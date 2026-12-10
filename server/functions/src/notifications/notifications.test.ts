import { test } from "node:test";
import * as assert from "node:assert/strict";
import {
  NEW_POST_MAX_RECIPIENTS,
  actorOf,
  brandOf,
  commentNotifs,
  declineTarget,
  declinedNotif,
  eventJoinedNotif,
  eventNotif,
  excerptOf,
  friendNotif,
  friendshipEvent,
  isAlreadyExists,
  likeNotif,
  newPostNotif,
  pairIdOf,
  postNotif,
  pushOf,
  reminderNotif,
  reminderWindow,
  routeOf,
  shareNotif,
  followNotif,
} from "./notifications";

const marie = actorOf("marie", { firstname: "Marie", lastname: "Curie", userProfileImage: { url: "https://img/full.jpg", compressedUrl: "https://img/small.jpg" } });
const paul = actorOf("paul", { firstname: "Paul", lastname: "", userProfileImage: { url: "https://img/paul.jpg", compressedUrl: null } });

test("actorOf : « Prénom Nom », miniature de préférence, valeurs de repli", () => {
  assert.deepEqual(marie, { id: "marie", name: "Marie Curie", avatarUrl: "https://img/small.jpg" });
  assert.deepEqual(paul, { id: "paul", name: "Paul", avatarUrl: "https://img/paul.jpg" });
  assert.deepEqual(actorOf("x", {}), { id: "x", name: "Quelqu'un", avatarUrl: null });
  assert.deepEqual(actorOf("x", null), { id: "x", name: "Quelqu'un", avatarUrl: null });
  assert.equal(actorOf("x", { userProfileImage: { url: "", compressedUrl: "" } }).avatarUrl, null);
  assert.equal(actorOf("x", { firstname: 42, lastname: "  Dupont " }).name, "Dupont");
});

test("actorOf : un compte pro est signé de sa fiche (pseudo = nom de l'établissement), un client de « Prénom Nom »", () => {
  const pro = { userType: "pro", pseudo: " Le Barav ", firstname: "Jean", lastname: "Gérant", userProfileImage: { url: "https://img/logo.png", compressedUrl: null } };
  assert.deepEqual(actorOf("gerant", pro), { id: "gerant", name: "Le Barav", avatarUrl: "https://img/logo.png" });
  assert.equal(actorOf("gerant", { ...pro, pseudo: " " }).name, "Jean Gérant"); // pseudo absent : repli sur l'identité
  assert.equal(actorOf("gerant", { userType: "pro" }).name, "Quelqu'un");
  assert.equal(actorOf("marie", { userType: "client", pseudo: "marie_c", firstname: "Marie", lastname: "Curie" }).name, "Marie Curie");
  assert.equal(actorOf("marie", { pseudo: "marie_c", firstname: "Marie", lastname: "Curie" }).name, "Marie Curie");
});

test("avatarUrl : https uniquement, sinon null (une URL du profil est libre : pas de http, javascript:, data: ni chemin relatif)", () => {
  const avatar = (url: unknown, compressedUrl: unknown = null) => actorOf("x", { userProfileImage: { url, compressedUrl } }).avatarUrl;
  assert.equal(avatar("https://img/a.jpg"), "https://img/a.jpg");
  assert.equal(avatar("HTTPS://img/a.jpg"), "HTTPS://img/a.jpg");
  assert.equal(avatar("http://img/a.jpg"), null);
  assert.equal(avatar("javascript:alert(1)"), null);
  assert.equal(avatar("data:image/png;base64,AAAA"), null);
  assert.equal(avatar("//img/a.jpg"), null);
  assert.equal(avatar("/a.jpg"), null);
  assert.equal(avatar("https://"), null);
  assert.equal(avatar(""), null);
  assert.equal(avatar(42), null);
  // la miniature http est écartée, l'original https la remplace
  assert.equal(avatar("https://img/full.jpg", "http://img/small.jpg"), "https://img/full.jpg");
  assert.equal(avatar("http://img/full.jpg", "https://img/small.jpg"), "https://img/small.jpg");
  assert.equal(actorOf("x", { userProfileImage: "https://img/a.jpg" }).avatarUrl, null);
});

test("routeOf : chemin sûr, sinon null (le client filtre sur [A-Za-z0-9_-]+)", () => {
  assert.equal(routeOf("post", "abc_12-X"), "/post/abc_12-X");
  assert.equal(routeOf("user", "u1"), "/user/u1");
  assert.equal(routeOf("event", "e.1"), null);
  assert.equal(routeOf("establishment", ""), null);
  assert.equal(routeOf("post", "../x"), null);
});

test("excerptOf : ≤ 140 caractères, coupe propre, rien si vide", () => {
  assert.equal(excerptOf("  Très bon  "), "Très bon");
  assert.equal(excerptOf("a".repeat(140)), "a".repeat(140));
  const long = excerptOf("b".repeat(300)) as string;
  assert.equal([...long].length, 140);
  assert.equal(long.endsWith("…"), true);
  // un emoji (deux unités UTF-16) n'est jamais coupé en deux
  const emojis = excerptOf("🍷".repeat(200)) as string;
  assert.equal([...emojis].length, 140);
  assert.equal(emojis, "🍷".repeat(139) + "…");
  assert.equal(excerptOf("   "), undefined);
  assert.equal(excerptOf(undefined), undefined);
  assert.equal(excerptOf(12), undefined);
});

test("like : au nom du liker, vers l'auteur du post, id déterministe, avec push", () => {
  const n = likeNotif({ postId: "p1", postAuthorId: "paul", actor: marie });
  assert.deepEqual(n, {
    to: "paul",
    notif: {
      id: "like-p1-marie",
      push: true,
      doc: {
        type: "like",
        title: "Marie Curie",
        body: "a aimé votre publication.",
        avatarUrl: "https://img/small.jpg",
        route: "/post/p1",
        actorId: "marie",
        isRead: false,
      },
    },
  });
});

test("like : jamais à soi-même, rien sans auteur connu", () => {
  assert.equal(likeNotif({ postId: "p1", postAuthorId: "marie", actor: marie }), null);
  assert.equal(likeNotif({ postId: "p1", postAuthorId: undefined, actor: marie }), null);
  assert.equal(likeNotif({ postId: "p1", postAuthorId: "", actor: marie }), null);
});

test("commentaire simple : l'auteur du post reçoit « comment » avec l'extrait", () => {
  const out = commentNotifs({ postId: "p1", commentId: "c1", postAuthorId: "paul", parentAuthorId: undefined, actor: marie, text: "Superbe cuvée !" });
  assert.equal(out.length, 1);
  assert.equal(out[0].to, "paul");
  assert.deepEqual(out[0].notif, {
    id: "comment-c1",
    push: true,
    doc: {
      type: "comment",
      title: "Marie Curie",
      body: "a laissé un commentaire.",
      avatarUrl: "https://img/small.jpg",
      excerpt: "Superbe cuvée !",
      route: "/post/p1",
      actorId: "marie",
      isRead: false,
    },
  });
});

test("commentaire sans texte exploitable : pas de champ excerpt", () => {
  const [n] = commentNotifs({ postId: "p1", commentId: "c1", postAuthorId: "paul", parentAuthorId: undefined, actor: marie, text: "  " });
  assert.equal("excerpt" in n.notif.doc, false);
});

test("réponse : l'auteur du commentaire parent reçoit « reply », l'auteur du post « comment »", () => {
  const out = commentNotifs({ postId: "p1", commentId: "c2", postAuthorId: "paul", parentAuthorId: "lea", actor: marie, text: "Merci" });
  assert.deepEqual(out.map((o) => [o.to, o.notif.doc.type, o.notif.doc.body]), [
    ["lea", "reply", "a répondu à votre commentaire."],
    ["paul", "comment", "a laissé un commentaire."],
  ]);
  assert.deepEqual(out.map((o) => o.notif.id), ["comment-c2", "comment-c2"]); // deux boîtes différentes
  assert.deepEqual(out.map((o) => o.notif.doc.route), ["/post/p1", "/post/p1"]);
});

test("réponse à l'auteur du post : une seule notification, « reply » prioritaire", () => {
  const out = commentNotifs({ postId: "p1", commentId: "c2", postAuthorId: "paul", parentAuthorId: "paul", actor: marie, text: "Merci" });
  assert.deepEqual(out.map((o) => [o.to, o.notif.doc.type]), [["paul", "reply"]]);
});

test("jamais à soi-même : réponse à son propre commentaire, commentaire sur son propre post", () => {
  const own = commentNotifs({ postId: "p1", commentId: "c3", postAuthorId: "paul", parentAuthorId: "marie", actor: marie, text: "Suite" });
  assert.deepEqual(own.map((o) => [o.to, o.notif.doc.type]), [["paul", "comment"]]);
  const onOwnPost = commentNotifs({ postId: "p1", commentId: "c4", postAuthorId: "marie", parentAuthorId: undefined, actor: marie, text: "Hop" });
  assert.deepEqual(onOwnPost, []);
  const replyOnOwnPost = commentNotifs({ postId: "p1", commentId: "c5", postAuthorId: "marie", parentAuthorId: "lea", actor: marie, text: "Hop" });
  assert.deepEqual(replyOnOwnPost.map((o) => [o.to, o.notif.doc.type]), [["lea", "reply"]]);
});

test("commentaire : auteur du post inconnu ou parent introuvable ne produisent rien de plus", () => {
  assert.deepEqual(commentNotifs({ postId: "p1", commentId: "c6", postAuthorId: undefined, parentAuthorId: undefined, actor: marie, text: "x" }), []);
  const out = commentNotifs({ postId: "p1", commentId: "c6", postAuthorId: "paul", parentAuthorId: "", actor: marie, text: "x" });
  assert.deepEqual(out.map((o) => o.to), ["paul"]);
});

test("friendshipEvent : demande à la création en attente, acceptation au passage pending → accepted", () => {
  const pending = { participants: ["marie", "paul"], from: "marie", to: "paul", status: "pending" };
  assert.deepEqual(friendshipEvent(undefined, pending), { type: "friend_request", actorId: "marie", to: "paul" });
  assert.deepEqual(friendshipEvent(pending, { ...pending, status: "accepted" }), { type: "friend_accepted", actorId: "paul", to: "marie" });
});

test("friendshipEvent : relance, suppression, création déjà acceptée ou issue du seed ne génèrent rien", () => {
  const pending = { from: "marie", to: "paul", status: "pending" };
  assert.equal(friendshipEvent(pending, { ...pending, sentAt: 2 }), null); // relance de l'expéditeur
  assert.equal(friendshipEvent(pending, undefined), null); // refus ou annulation : le document disparaît
  assert.equal(friendshipEvent({ ...pending, status: "accepted" }, undefined), null); // retrait d'un ami
  assert.equal(friendshipEvent(undefined, { ...pending, status: "accepted" }), null);
  assert.equal(friendshipEvent(undefined, { ...pending, seed: true }), null);
  assert.equal(friendshipEvent(pending, { ...pending, status: "accepted", seed: true }), null);
  assert.equal(friendshipEvent({ ...pending, status: "accepted" }, { ...pending, status: "accepted" }), null);
  assert.equal(friendshipEvent(undefined, { from: "marie", to: "marie", status: "pending" }), null);
  assert.equal(friendshipEvent(undefined, { from: "marie", status: "pending" }), null);
  assert.equal(friendshipEvent(undefined, undefined), null);
});

test("amis : id par paire, route vers le profil de l'auteur, pas de push (le client le pousse déjà)", () => {
  const req = friendNotif({ type: "friend_request", pairId: "marie_paul", actor: marie, to: "paul" });
  assert.deepEqual(req, {
    to: "paul",
    notif: {
      id: "friend_request-marie_paul",
      push: false,
      doc: {
        type: "friend_request",
        title: "Marie Curie",
        body: "vous a envoyé une demande d'ami.",
        avatarUrl: "https://img/small.jpg",
        route: "/user/marie",
        actorId: "marie",
        isRead: false,
      },
    },
  });
  const acc = friendNotif({ type: "friend_accepted", pairId: "marie_paul", actor: paul, to: "marie" });
  assert.equal(acc.notif.id, "friend_accepted-marie_paul");
  assert.equal(acc.notif.doc.body, "a accepté votre demande d'ami.");
  assert.equal(acc.notif.doc.route, "/user/paul");
  assert.equal(acc.to, "marie");
});

test("publication : au propriétaire de l'établissement, au nom de l'auteur, id déterministe, avec push, extrait de la description", () => {
  const n = postNotif({ postId: "p1", establishmentId: "est1", ownerId: "gerant", authorId: "marie", actor: marie, description: "  Un rouge souple et fruité.  " });
  assert.deepEqual(n, {
    to: "gerant",
    notif: {
      id: "post-p1",
      push: true,
      doc: {
        type: "post",
        title: "Marie Curie",
        body: "a publié une dégustation chez vous.",
        avatarUrl: "https://img/small.jpg",
        excerpt: "Un rouge souple et fruité.",
        route: "/establishment/est1",
        actorId: "marie",
        isRead: false,
      },
    },
  });
});

test("publication : l'auteur n'est jamais notifié de sa propre publication, ni un propriétaire absent ou vide", () => {
  const base = { postId: "p1", establishmentId: "est1", authorId: "marie", actor: marie, description: "x" };
  assert.equal(postNotif({ ...base, ownerId: "marie" }), null);
  assert.equal(postNotif({ ...base, ownerId: undefined }), null);
  assert.equal(postNotif({ ...base, ownerId: null }), null);
  assert.equal(postNotif({ ...base, ownerId: "" }), null);
  assert.equal(postNotif({ ...base, ownerId: 42 }), null);
  assert.equal(postNotif({ ...base, ownerId: "a/b" }), null); // pas un identifiant de document
  assert.equal(postNotif({ ...base, ownerId: "x".repeat(129) }), null);
});

test("publication : l'id ne dépend que du post, l'extrait est coupé à 140 caractères, sans description pas d'extrait", () => {
  const base = { establishmentId: "est1", ownerId: "gerant", authorId: "marie", actor: marie };
  const a = postNotif({ ...base, postId: "p1", description: "premier" }) as NonNullable<ReturnType<typeof postNotif>>;
  const b = postNotif({ ...base, postId: "p1", description: "autre texte", actor: paul }) as NonNullable<ReturnType<typeof postNotif>>;
  assert.equal(a.notif.id, "post-p1");
  assert.equal(b.notif.id, "post-p1"); // un rejeu retombe sur le même document
  assert.equal(postNotif({ ...base, postId: "p2", description: "x" })?.notif.id, "post-p2");
  const long = postNotif({ ...base, postId: "p1", description: "c".repeat(300) })?.notif.doc.excerpt as string;
  assert.equal([...long].length, 140);
  assert.equal(long.endsWith("…"), true);
  for (const description of ["", "   ", undefined, null, 12]) {
    assert.equal("excerpt" in (postNotif({ ...base, postId: "p1", description })?.notif.doc as object), false);
  }
});

test("publication : identifiant d'établissement qui n'est pas simple → notification créée sans route", () => {
  const base = { postId: "p1", ownerId: "gerant", authorId: "marie", actor: marie, description: "x" };
  for (const establishmentId of ["a/b", "../x", "e.1", "", undefined]) {
    const n = postNotif({ ...base, establishmentId });
    assert.equal(n?.to, "gerant");
    assert.equal(n?.notif.doc.route, null);
  }
});

const brand = { name: "Le Barav", logoUrl: "https://img/logo.png", ownerUid: "gerant" };

test("brandOf : la fiche établissement fait foi, le nom de l'évènement sert de repli", () => {
  assert.deepEqual(brandOf({ name: " Le Barav ", logoUrl: "https://img/logo.png", ownerUid: "gerant" }, "Ancien nom"), brand);
  assert.deepEqual(brandOf({ logoUrl: "", ownerUid: 7 }, "Ancien nom"), { name: "Ancien nom", logoUrl: null, ownerUid: null });
  assert.deepEqual(brandOf(undefined, "Ancien nom"), { name: "Ancien nom", logoUrl: null, ownerUid: null });
  assert.deepEqual(brandOf(undefined, undefined), { name: "", logoUrl: null, ownerUid: null });
  assert.equal(brandOf({ name: "Le Barav", logoUrl: "http://img/logo.png" }, "").logoUrl, null); // https uniquement
  assert.equal(brandOf({ name: "Le Barav", logoUrl: "javascript:alert(1)" }, "").logoUrl, null);
});

test("évènement modifié : au nom de l'établissement, id horodaté, route vers l'évènement", () => {
  const n = eventNotif({ type: "event_updated", eventId: "e1", establishmentId: "est1", brand, body: "« Dégustation » : nouvelle date.", tsMillis: 1760000000000 });
  assert.deepEqual(n, {
    id: "event_updated-e1-1760000000000",
    push: false,
    doc: {
      type: "event_updated",
      title: "Le Barav",
      body: "« Dégustation » : nouvelle date.",
      avatarUrl: "https://img/logo.png",
      route: "/event/e1",
      actorId: "gerant",
      isRead: false,
    },
  });
});

test("évènement annulé : id sans horodatage, route vers l'établissement (l'évènement n'existe plus)", () => {
  const n = eventNotif({ type: "event_cancelled", eventId: "e1", establishmentId: "est1", brand, body: "« Dégustation » est annulé.", tsMillis: 5 });
  assert.equal(n.id, "event_cancelled-e1");
  assert.equal(n.doc.route, "/establishment/est1");
  const sans = eventNotif({ type: "event_cancelled", eventId: "e1", establishmentId: "", brand: { name: "", logoUrl: null, ownerUid: null }, body: "x", tsMillis: 5 });
  assert.equal(sans.doc.route, null);
  assert.equal(sans.doc.title, "WineShare");
  assert.equal(sans.doc.avatarUrl, null);
  assert.equal(sans.doc.actorId, null);
});

test("pushOf : document racine notifications lu par onCreateNotification, route et id dans metadata", () => {
  const { to, notif } = likeNotif({ postId: "p1", postAuthorId: "paul", actor: marie }) as NonNullable<ReturnType<typeof likeNotif>>;
  assert.deepEqual(pushOf(to, notif), {
    sendToIds: ["paul"],
    title: "Marie Curie",
    body: "a aimé votre publication.",
    type: "like",
    toTopic: false,
    topic: "",
    metadata: { route: "/post/p1", notificationId: "like-p1-marie" },
  });
});

test("isAlreadyExists : code gRPC 6 ou « already-exists », rien d'autre", () => {
  assert.equal(isAlreadyExists({ code: 6 }), true);
  assert.equal(isAlreadyExists({ code: "already-exists" }), true);
  assert.equal(isAlreadyExists({ code: 5 }), false);
  assert.equal(isAlreadyExists(new Error("boom")), false);
  assert.equal(isAlreadyExists(null), false);
});

// ───────────────────────── les quatre notifications du 21/10 ─────────────────────────

test("shareNotif : à l'auteur du post, en push, une entrée par compte et par publication", () => {
  const n = shareNotif({ postId: "p1", postAuthorId: "paul", actor: marie });
  assert.deepEqual(n, {
    to: "paul",
    notif: {
      id: "share-p1-marie",
      push: true,
      doc: { type: "share", title: "Marie Curie", body: "a partagé votre publication.", avatarUrl: "https://img/small.jpg", route: "/post/p1", actorId: "marie", isRead: false },
    },
  });
});

test("shareNotif : jamais à soi-même, ni à un auteur illisible (le destinataire sert de chemin Firestore)", () => {
  assert.equal(shareNotif({ postId: "p1", postAuthorId: "marie", actor: marie }), null);
  for (const author of [undefined, null, "", 42, {}, "a/b", "x".repeat(129)]) assert.equal(shareNotif({ postId: "p1", postAuthorId: author, actor: marie }), null, String(author));
});

test("newPostNotif : une entrée par auteur et par jour (jour de Paris), en push, vers la première publication du jour", () => {
  const n = newPostNotif({ postId: "p1", actor: marie, day: "2026-10-21" });
  assert.deepEqual(n, {
    id: "new_post-marie-2026-10-21",
    push: true,
    doc: { type: "new_post", title: "Marie Curie", body: "a publié une nouvelle dégustation.", avatarUrl: "https://img/small.jpg", route: "/post/p1", actorId: "marie", isRead: false },
  });
  assert.notEqual(newPostNotif({ postId: "p2", actor: marie, day: "2026-10-22" }).id, n.id, "un nouveau jour, une nouvelle entrée");
  assert.notEqual(newPostNotif({ postId: "p2", actor: paul, day: "2026-10-21" }).id, n.id, "un autre auteur, une autre entrée");
  assert.equal(NEW_POST_MAX_RECIPIENTS, 100);
});

test("declineTarget : l'expéditeur d'une demande en attente, seulement pour son destinataire", () => {
  const pending = { from: "alice", to: "bob", status: "pending" };
  assert.equal(declineTarget(pending, "bob"), "alice");
  assert.equal(declineTarget(pending, "alice"), null, "l'expéditeur annule, il ne refuse pas");
  assert.equal(declineTarget(pending, "mallory"), null, "un tiers ne refuse rien");
  assert.equal(declineTarget({ ...pending, status: "accepted" }, "bob"), null, "une amitié se retire, elle ne se refuse pas");
  for (const bad of [undefined, null, "x", 42, {}, { from: "alice", status: "pending" }, { to: "bob", status: "pending" }, { from: "bob", to: "bob", status: "pending" }]) {
    assert.equal(declineTarget(bad, "bob"), null, JSON.stringify(bad));
  }
  assert.equal(declineTarget({ from: "a/b", to: "bob", status: "pending" }, "bob"), null, "expéditeur illisible");
});

test("declinedNotif : à l'expéditeur, interne seulement, une entrée par paire, route vers le profil de celui qui refuse", () => {
  assert.deepEqual(declinedNotif({ pairId: "alice_bob", actor: paul, to: "alice" }), {
    to: "alice",
    notif: {
      id: "friend_declined-alice_bob",
      push: false,
      doc: { type: "friend_declined", title: "Paul", body: "a refusé votre demande d'ami.", avatarUrl: "https://img/paul.jpg", route: "/user/paul", actorId: "paul", isRead: false },
    },
  });
});

test("reminderWindow : les évènements qui commencent dans 23 à 25 heures (plus large que le pas d'une heure : un passage manqué est rattrapé)", () => {
  const { from, to } = reminderWindow(new Date("2026-10-21T10:00:00Z"));
  assert.equal(from.toISOString(), "2026-10-22T09:00:00.000Z");
  assert.equal(to.toISOString(), "2026-10-22T11:00:00.000Z");
});

test("reminderNotif : le même document pour chaque inscrit, signé de la fiche, route vers l'évènement", () => {
  const brand = brandOf({ name: " Le Barav ", logoUrl: "https://img/logo.png", ownerUid: "owner" }, "");
  assert.deepEqual(reminderNotif({ eventId: "e1", brand, title: "Soirée Bordeaux", range: "sam. 13 juin, 19h – 22h" }), {
    id: "event_reminder-e1",
    push: false, // le push groupé part avec `notifyParticipants`, comme pour un évènement modifié
    doc: {
      type: "event_reminder",
      title: "Le Barav",
      body: "Rappel : « Soirée Bordeaux » a lieu dans 24 h, sam. 13 juin, 19h – 22h.",
      avatarUrl: "https://img/logo.png",
      route: "/event/e1",
      actorId: "owner",
      isRead: false,
    },
  });
  assert.equal(reminderNotif({ eventId: "e1", brand: brandOf(null, ""), title: "T", range: "r" }).doc.title, "WineShare", "sans nom de fiche : le nom de l'app");
  assert.equal(reminderNotif({ eventId: "a/b", brand, title: "T", range: "r" }).doc.route, null, "identifiant illisible : pas de route");
});

test("pairIdOf : les deux uids triés, joints par « _ », dans les deux sens (même formule que les règles et le client)", () => {
  assert.equal(pairIdOf("bob", "alice"), "alice_bob");
  assert.equal(pairIdOf("alice", "bob"), "alice_bob");
});


test("eventJoinedNotif : au propriétaire de la fiche, id par évènement et inscrit, route vers l'établissement", () => {
  const n = eventJoinedNotif({ eventId: "e1", title: "Atelier", establishmentId: "est1", ownerId: "gerant", actor: marie });
  assert.deepEqual(n, {
    to: "gerant",
    notif: {
      id: "event_joined-e1-marie",
      push: true,
      doc: {
        type: "event_joined",
        title: "Marie Curie",
        body: "s'est inscrit à « Atelier ».",
        avatarUrl: "https://img/small.jpg",
        route: "/establishment/est1",
        actorId: "marie",
        isRead: false,
      },
    },
  });
});

test("eventJoinedNotif : rien si le propriétaire est introuvable, invalide ou s'inscrit lui-même", () => {
  const base = { eventId: "e1", title: "Atelier", establishmentId: "est1", actor: marie };
  assert.equal(eventJoinedNotif({ ...base, ownerId: "marie" }), null);
  assert.equal(eventJoinedNotif({ ...base, ownerId: undefined }), null);
  assert.equal(eventJoinedNotif({ ...base, ownerId: "a/b" }), null);
});

test("followNotif : à la personne suivie, en push, une entrée par abonné, route vers le profil de l'abonné", () => {
  assert.deepEqual(followNotif({ followedId: "paul", actor: marie }), {
    to: "paul",
    notif: {
      id: "follow-paul-marie",
      push: true,
      doc: { type: "follow", title: "Marie Curie", body: "s'est abonné à votre profil.", avatarUrl: "https://img/small.jpg", route: "/user/marie", actorId: "marie", isRead: false },
    },
  });
});

test("followNotif : jamais à soi-même, ni à un identifiant illisible", () => {
  assert.equal(followNotif({ followedId: "marie", actor: marie }), null);
  for (const id of [undefined, null, "", 42, "a/b"]) assert.equal(followNotif({ followedId: id, actor: marie }), null, String(id));
});
