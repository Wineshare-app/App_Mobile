// Règles des demandes de push (collection racine `notifications`, firestore.rules). Un push s'adosse à un fait récent écrit
// par l'appelant : un message envoyé, une demande d'ami envoyée ou acceptée. Les données de départ (conversations, états datés)
// sont posées hors règles ; les faits récents et chaque demande de push passent par le SDK, avec les formes qu'écrivent les apps.
// Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { addDoc, collection, doc, getDoc, serverTimestamp, setDoc, Timestamp, updateDoc } from "firebase/firestore";
import { clients, seed, testEnv } from "./helpers.mjs";

let env, c;

const pair = (a, b) => [a, b].sort().join("_"); // id d'une paire : friendships et tchat 1-1
const ago = (minutes) => new Date(Date.now() - minutes * 60_000);
const FUTURE = Timestamp.fromDate(new Date("2100-01-01"));
const AB = pair("alice", "bob");
const CA = "carol_alice"; // conversation à deux dont l'id n'est pas trié (ancienne forme, relue par kosmos_chat)
const TCHATS = {
  [AB]: ["alice", "bob"],
  [CA]: ["alice", "carol"],
  group: ["alice", "bob", "carol"],
  // Formes qu'un client ne peut pas créer, posées pour isoler une clause de la règle de push.
  [pair("alice", "dave")]: ["alice", "eve"], // id de la paire alice-dave, mais dave n'en est pas participant
  [pair("alice", "alice")]: ["alice"], // conversation d'alice avec elle-même
};
// Forme écrite par MessageController.sendMessage (kosmos_chat) : MessageModel.toJson(), puis `sendAt` = horodatage serveur.
const message = (tchatId, sender, sendAt) => ({
  id: null, tchatId, senderId: sender, messageType: "text", replyTo: null, content: "Bonjour", metadata: {}, media: null,
  readBy: [sender], deleteBy: [], sendAt, sendStatus: "send", fromWeb: false, reactions: [],
});
const friendship = (from, to, extra) => ({ participants: [from, to].sort(), from, to, ...extra });

before(async () => {
  env = await testEnv();
  c = clients(env);
  await seed(env, async (ctx) => {
    const db = ctx.firestore();
    for (const [id, participants] of Object.entries(TCHATS)) {
      await setDoc(doc(db, "tchat", id), { participants, type: participants.length === 2 ? "oneToOne" : "group" });
    }
    await setDoc(doc(db, "tchat", AB, "messages", "old"), message(AB, "alice", ago(11)));
    await setDoc(doc(db, "tchat", AB, "messages", "9min"), message(AB, "alice", ago(9)));
    await setDoc(doc(db, "tchat", AB, "messages", "of-bob"), message(AB, "bob", new Date()));
    await setDoc(doc(db, "tchat", pair("alice", "dave"), "messages", "m6"), message(pair("alice", "dave"), "alice", new Date()));
    await setDoc(doc(db, "tchat", pair("alice", "alice"), "messages", "m7"), message(pair("alice", "alice"), "alice", new Date()));
    await setDoc(doc(db, "tchat", "group", "messages", "m2"), message("group", "alice", new Date()));
    await setDoc(doc(db, "friendships", pair("alice", "eve")), friendship("alice", "eve", { status: "pending", sentAt: ago(11) }));
    await setDoc(doc(db, "friendships", pair("bob", "carol")), friendship("bob", "carol", { status: "accepted", sentAt: ago(60), acceptedAt: ago(11) }));
    await setDoc(doc(db, "friendships", pair("bob", "dave")), friendship("bob", "dave", { status: "pending", sentAt: new Date() }));
    await setDoc(doc(db, "friendships", pair("carol", "dave")), friendship("carol", "dave", { status: "accepted" })); // sans acceptedAt
  });
});

after(async () => {
  await env?.cleanup();
});

// Forme écrite par NotifPermissionController.sendNotification (core_kosmos) : toujours les 7 clés, `topic` à null.
const push = (who, to, type, metadata, extra = {}) => addDoc(collection(c.fs(who), "notifications"), {
  sendToIds: to, title: "Titre", body: "Alice vous a envoyé un nouveau message", type, toTopic: false, topic: null, metadata, ...extra,
});
const tchatPush = (who, tchatId, messageId, to, extra) => push(who, to, "tchat_message",
  { tchatId, tchatPicture: null, tchatName: null, tchatType: tchatId === AB ? "oneToOne" : "group", messageId }, extra);
const requestPush = (who, to, extra) => push(who, [to], "friend_request", { uid: who }, extra);
const acceptedPush = (who, to, extra) => push(who, [to], "friend_accepted", { uid: who }, extra);

// Écritures des apps qui précèdent un push : message (kosmos_chat), invitation, relance et acceptation (FriendRepository).
const msg = (who, tchatId, id) => doc(c.fs(who), "tchat", tchatId, "messages", id);
const write = (who, tchatId, id) => setDoc(msg(who, tchatId, id), message(tchatId, who, serverTimestamp()));
const friend = (who, other) => doc(c.fs(who), "friendships", pair(who, other));
const invite = (who, to) => setDoc(friend(who, to), friendship(who, to, { status: "pending", sentAt: serverTimestamp() }));
const accept = (who, from) => updateDoc(friend(who, from), { status: "accepted", acceptedAt: serverTimestamp() });
// Date choisie hors règles, pour vérifier la borne vers le futur de la fenêtre anti-rejeu.
const backdate = (path, fields) => seed(env, (ctx) => updateDoc(doc(ctx.firestore(), path), fields));

describe("tchat_message : conversation à deux", () => {
  test("alice écrit un message à bob, puis demande le push", async () => {
    await assertSucceeds(write("alice", AB, "m1"));
    await assertSucceeds(tchatPush("alice", AB, "m1", ["bob"]));
  });
  test("même push avec body null", async () => {
    await assertSucceeds(tchatPush("alice", AB, "m1", ["bob"], { body: null }));
  });
  test("titre de 100 caractères, corps de 300", async () => {
    await assertSucceeds(tchatPush("alice", AB, "m1", ["bob"], { title: "t".repeat(100), body: "b".repeat(300) }));
  });
  test("message vieux de 9 minutes", async () => {
    await assertSucceeds(tchatPush("alice", AB, "9min", ["bob"]));
  });
  test("message vieux de 11 minutes (rejeu) : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "old", ["bob"]));
  });
  test("message inexistant : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "none", ["bob"]));
  });
  test("message de bob présenté par alice : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "of-bob", ["bob"]));
  });
  test("eve, hors conversation, présente le message d'alice : refusé", async () => {
    await assertFails(tchatPush("eve", AB, "m1", ["bob"]));
  });
  test("destinataire qui n'est pas l'autre membre de la paire : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "m1", ["dave"]));
  });
  test("deux destinataires, dont un hors conversation : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "m1", ["bob", "dave"]));
  });
  test("deux destinataires, dont l'appelant : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "m1", ["alice", "bob"]));
  });
  test("push à un destinataire qui n'est pas participant de la conversation de leur paire : refusé", async () => {
    await assertFails(tchatPush("alice", pair("alice", "dave"), "m6", ["dave"]));
  });
  test("push à soi-même : refusé", async () => {
    await assertFails(tchatPush("alice", pair("alice", "alice"), "m7", ["alice"]));
  });
  test("alice ne s'attribue pas le message de bob pour s'y adosser", async () => {
    await assertFails(updateDoc(msg("alice", AB, "of-bob"), { senderId: "alice" }));
  });
  test("conversation inexistante : refusé", async () => {
    await assertFails(tchatPush("alice", "no-tchat", "m1", ["bob"]));
  });
  test("sans connexion : refusé", async () => {
    await assertFails(tchatPush(null, AB, "m1", ["bob"]));
  });
});

describe("forme du document", () => {
  const META = { tchatId: AB, tchatPicture: null, tchatName: null, tchatType: "oneToOne", messageId: "m1" };
  const refused = [
    ["clé en trop (sendingStatus)", { sendingStatus: "sent" }],
    ["toTopic vrai", { toTopic: true }],
    ["topic renseigné", { topic: "all" }],
    ["titre de 101 caractères", { title: "t".repeat(101) }],
    ["titre null", { title: null }],
    ["corps de 301 caractères", { body: "b".repeat(301) }],
    ["corps qui n'est pas une chaîne", { body: 42 }],
    ["metadata null", { metadata: null }],
    ["metadata sans tchatId", { metadata: { messageId: "m1" } }],
    ["metadata avec une clé en trop (route)", { metadata: { ...META, route: "/user/alice" } }],
    ["tchatName de 201 caractères", { metadata: { ...META, tchatName: "n".repeat(201) } }],
    ["tchatPicture de 2001 caractères", { metadata: { ...META, tchatPicture: "p".repeat(2001) } }],
    ["tchatType en map", { metadata: { ...META, tchatType: { texte: "libre" } } }],
    ["sendToIds qui n'est pas une liste", { sendToIds: "bob" }],
    ...["default", "like", "comment", "new_post", "event_reminder", null].map((type) => [`type ${JSON.stringify(type)} (serveur seul)`, { type }]),
  ];
  for (const [label, extra] of refused) {
    test(`${label} : refusé`, async () => {
      await assertFails(tchatPush("alice", AB, "m1", ["bob"], extra));
    });
  }
  test("sans type : refusé", async () => {
    await assertFails(addDoc(collection(c.fs("alice"), "notifications"), { sendToIds: ["bob"], title: "Titre", body: null, toTopic: false, topic: null, metadata: {} }));
  });
  test("aucune lecture des demandes de push", async () => {
    await assertFails(getDoc(doc(c.fs("bob"), "notifications", "x")));
  });
});

describe("tchat_message : un seul destinataire, conversation à deux seulement", () => {
  test("aucun destinataire : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "m1", []));
  });
  test("conversation à l'id non trié : push accepté", async () => {
    await assertSucceeds(write("alice", CA, "m4"));
    await assertSucceeds(tchatPush("alice", CA, "m4", ["carol"]));
  });
  test("groupe : push aux deux autres membres, ou à un seul, refusé", async () => {
    await assertFails(tchatPush("alice", "group", "m2", ["bob", "carol"]));
    await assertFails(tchatPush("alice", "group", "m2", ["bob"]));
  });
  test("message du groupe présenté pour la conversation à deux : refusé", async () => {
    await assertFails(tchatPush("alice", AB, "m2", ["bob"]));
  });
  test("alice ne fabrique pas un groupe avec dave et eve", async () => {
    await assertFails(setDoc(doc(c.fs("alice"), "tchat", "made"), { participants: ["alice", "dave", "eve"], type: "group" }));
  });
  test("message daté dans le futur : refusé", async () => {
    await backdate(`tchat/${AB}/messages/m1`, { sendAt: FUTURE });
    await assertFails(tchatPush("alice", AB, "m1", ["bob"]));
  });
});

describe("friend_request : envoi, relance", () => {
  test("demande d'ami inexistante (alice → dave) : refusé", async () => {
    await assertFails(requestPush("alice", "dave"));
  });
  test("alice invite bob, puis demande le push", async () => {
    await assertSucceeds(invite("alice", "bob"));
    await assertSucceeds(requestPush("alice", "bob"));
  });
  test("metadata.uid d'un autre compte : refusé", async () => {
    await assertFails(requestPush("alice", "bob", { metadata: { uid: "carol" } }));
  });
  test("metadata avec une clé en trop (route) : refusé", async () => {
    await assertFails(requestPush("alice", "bob", { metadata: { uid: "alice", route: "/user/alice" } }));
  });
  test("deux destinataires : refusé", async () => {
    await assertFails(requestPush("alice", "bob", { sendToIds: ["bob", "carol"] }));
  });
  test("bob, destinataire de la demande, ne pousse pas friend_request à alice", async () => {
    await assertFails(requestPush("bob", "alice"));
  });
  test("eve ne pousse pas la demande d'alice à bob", async () => {
    await assertFails(requestPush("eve", "bob", { metadata: { uid: "alice" } }));
  });
  test("friend_accepted alors que la demande est en attente : refusé", async () => {
    await assertFails(acceptedPush("bob", "alice"));
  });
  test("demande vieille de 11 minutes (alice → eve) : refusé", async () => {
    await assertFails(requestPush("alice", "eve"));
  });
  test("alice relance eve (sentAt serveur), puis demande le push", async () => {
    await assertSucceeds(updateDoc(friend("alice", "eve"), { sentAt: serverTimestamp() }));
    await assertSucceeds(requestPush("alice", "eve"));
  });
  test("demande datée dans le futur : refusé", async () => {
    await backdate(`friendships/${pair("alice", "eve")}`, { sentAt: FUTURE });
    await assertFails(requestPush("alice", "eve"));
  });
});

describe("friend_accepted : bouton Accepter, invitation croisée", () => {
  test("bob accepte la demande d'alice, puis demande le push", async () => {
    await assertSucceeds(accept("bob", "alice"));
    await assertSucceeds(acceptedPush("bob", "alice"));
  });
  test("alice, auteure de la demande, ne pousse pas friend_accepted à bob", async () => {
    await assertFails(acceptedPush("alice", "bob"));
  });
  test("friend_request sur une amitié acceptée : refusé", async () => {
    await assertFails(requestPush("alice", "bob"));
  });
  test("metadata.uid d'un autre compte : refusé", async () => {
    await assertFails(acceptedPush("bob", "alice", { metadata: { uid: "alice" } }));
  });
  test("metadata avec une clé en trop (route) : refusé", async () => {
    await assertFails(acceptedPush("bob", "alice", { metadata: { uid: "bob", route: "/user/bob" } }));
  });
  test("invitation croisée : carol invite alice, alice accepte en l'invitant à son tour", async () => {
    await assertSucceeds(invite("carol", "alice"));
    await assertSucceeds(requestPush("carol", "alice"));
    await assertSucceeds(accept("alice", "carol"));
    await assertSucceeds(acceptedPush("alice", "carol"));
  });
  test("amitié acceptée il y a 11 minutes (carol → bob) : refusé", async () => {
    await assertFails(acceptedPush("carol", "bob"));
  });
  test("amitié sans acceptedAt (dave → carol) : refusé", async () => {
    await assertFails(acceptedPush("dave", "carol"));
  });
  test("acceptation datée dans le futur : refusé", async () => {
    await backdate(`friendships/${pair("bob", "dave")}`, { status: "accepted", acceptedAt: FUTURE });
    await assertFails(acceptedPush("dave", "bob"));
  });
});
