// Règles de la messagerie (`tchat` et `tchat/{id}/messages`, package kosmos_chat), firestore.rules. Une conversation
// n'appartient qu'à sa paire : un tiers ne la crée pas à sa place, ne s'y ajoute pas, n'y lit rien, et un message garde son
// expéditeur. Les charges sont celles qu'écrit kosmos_chat. Lancement : npm test (dans rules-tests/).
import { after, before, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import {
  arrayRemove, arrayUnion, collection, deleteDoc, deleteField, doc, getDoc, getDocs, query, serverTimestamp, setDoc, Timestamp,
  updateDoc, where,
} from "firebase/firestore";
import { clients, testEnv } from "./helpers.mjs";

let env, c;

const pair = (a, b) => [a, b].sort().join("_"); // id que calcule kosmos_chat : les deux uids triés
const AB = pair("alice", "bob"), AC = pair("alice", "carol"), AD = pair("alice", "dave");
const CB = "carol_bob"; // id non trié : ancienne forme, que kosmos_chat relit encore
const GROUP = "eve_3f2a9c1e-7b1d-11ef-8f0a-0242ac120002"; // id d'un groupe : créateur_uuid

before(async () => {
  env = await testEnv();
  c = clients(env);
});

after(async () => {
  await env?.cleanup();
});

const tchat = (uid, id) => doc(c.fs(uid), "tchat", id);
const msg = (uid, id, messageId) => doc(c.fs(uid), "tchat", id, "messages", messageId);

// TchatController.createTchat(TchatType.oneToOne, userId1: moi, userId2: l'autre). L'id est trié, `participants` ne l'est pas.
const created = (me, other, extra) => ({
  type: "oneToOne", lastMessageSentAt: serverTimestamp(), isGroup: false, participants: [me, other],
  adminId: me, restrictTchatUntilAccepted: false, lastMessageSeenBy: [other], ...extra,
});
// MessageModel.toJson() puis `sendAt` = horodatage serveur (MessageController.sendMessage).
const message = (id, sender, extra) => ({
  id: null, tchatId: id, senderId: sender, messageType: "text", replyTo: null, content: "Bonjour", metadata: {}, media: null,
  readBy: [sender], deleteBy: [], sendAt: serverTimestamp(), sendStatus: "send", fromWeb: false, reactions: [], ...extra,
});
// Seconde écriture de sendMessage : le dernier message, recopié dans la conversation.
const lastMessage = (uid, id) => updateDoc(tchat(uid, id), {
  lastMessage: message(id, uid), deletedMessageHistory: {}, lastMessageSeenBy: [uid], lastMessageSentAt: serverTimestamp(),
});

describe("ouverture d'une conversation à deux (tchatExist puis createTchat)", () => {
  test("alice lit l'id de sa paire avec bob, encore absent", async () => {
    await assertSucceeds(getDoc(tchat("alice", AB)));
  });
  test("eve ne lit pas l'id de la paire alice-bob, même absent", async () => {
    await assertFails(getDoc(tchat("eve", AB)));
  });
  test("alice crée la conversation avec bob", async () => {
    await assertSucceeds(setDoc(tchat("alice", AB), created("alice", "bob")));
  });
  test("bob l'ouvre au même instant : son createTchat réécrit la liste dans son ordre", async () => {
    await assertSucceeds(setDoc(tchat("bob", AB), created("bob", "alice")));
  });
  test("carol crée la conversation avec alice (l'appelante en second dans l'id trié)", async () => {
    await assertSucceeds(setDoc(tchat("carol", AC), created("carol", "alice")));
  });
  test("bob crée sa conversation avec carol sous l'id non trié", async () => {
    await assertSucceeds(setDoc(tchat("bob", CB), created("bob", "carol")));
  });
  test("bob relit la conversation, eve ne la lit pas", async () => {
    await assertSucceeds(getDoc(tchat("bob", AB)));
    await assertFails(getDoc(tchat("eve", AB)));
  });
  test("alice liste ses conversations (requête de kosmos_chat), eve ne liste pas celles d'alice", async () => {
    await assertSucceeds(getDocs(query(collection(c.fs("alice"), "tchat"), where("participants", "array-contains", "alice"))));
    await assertFails(getDocs(query(collection(c.fs("eve"), "tchat"), where("participants", "array-contains", "alice"))));
  });
  test("sans connexion : ni lecture ni création", async () => {
    await assertFails(getDoc(tchat(null, AB)));
    await assertFails(setDoc(tchat(null, AD), created("alice", "dave")));
  });
});

describe("un tiers ne prépare pas la conversation des autres", () => {
  const squat = (uid, id, participants) => setDoc(tchat(uid, id), created(uid, "dave", { participants }));
  test("eve crée tchat/{alice_dave} en s'y ajoutant en tête ou en fin : refusé", async () => {
    await assertFails(squat("eve", AD, ["eve", "alice", "dave"]));
    await assertFails(squat("eve", AD, ["alice", "dave", "eve"]));
  });
  test("eve crée tchat/{alice_dave} sans y figurer : refusé", async () => {
    await assertFails(squat("eve", AD, ["alice", "dave"]));
  });
  test("eve crée tchat/{alice_dave} avec elle et alice : refusé", async () => {
    await assertFails(squat("eve", AD, ["eve", "alice"]));
  });
  test("eve crée une conversation à deux sous un id libre : refusé", async () => {
    await assertFails(squat("eve", GROUP, ["eve", "alice"]));
  });
  test("eve crée un groupe (id créateur_uuid, trois participants) : refusé", async () => {
    await assertFails(setDoc(tchat("eve", GROUP), {
      type: "group", lastMessageSentAt: serverTimestamp(), isGroup: true, participants: ["eve", "alice", "dave"], id: GROUP, adminId: "eve", tchatName: "Groupe",
    }));
  });
  test("formes invalides : conversation avec soi-même, un seul participant, map, sans participants", async () => {
    await assertFails(squat("alice", pair("alice", "alice"), ["alice", "alice"]));
    await assertFails(squat("alice", AD, ["alice"]));
    await assertFails(squat("alice", AD, { alice: true, dave: true }));
    await assertFails(setDoc(tchat("alice", AD), { type: "oneToOne", isGroup: false, adminId: "alice" }));
  });
  test("alice ouvre ensuite sa conversation avec dave, eve la sienne avec alice", async () => {
    await assertSucceeds(setDoc(tchat("alice", AD), created("alice", "dave")));
    await assertSucceeds(setDoc(tchat("eve", pair("alice", "eve")), created("eve", "alice")));
  });
});

describe("mise à jour de la conversation : les champs de kosmos_chat, jamais les membres", () => {
  test("dernier message recopié par alice puis par bob (sendMessage)", async () => {
    await assertSucceeds(lastMessage("alice", AB));
    await assertSucceeds(lastMessage("bob", AB));
  });
  test("bob marque la conversation lue (setLastMessageRead)", async () => {
    await assertSucceeds(updateDoc(tchat("bob", AB), { lastMessageSeenBy: arrayUnion("bob") }));
  });
  test("alice coupe le son (updateMute)", async () => {
    await assertSucceeds(updateDoc(tchat("alice", AB), { chatMutedBy: arrayUnion("alice") }));
  });
  test("alice supprime la conversation pour elle (deleteTchat)", async () => {
    await assertSucceeds(updateDoc(tchat("alice", AB), { deletedBy: arrayUnion({ userId: "alice", deletedAt: Timestamp.now() }) }));
  });
  test("bob bloque puis débloque alice (reportAndBlockTchat, unlockTchat)", async () => {
    const reset = { restrictedAccessRequesterId: null, restrictedAccessPendingForUserId: null, restrictedAccessRefusedRequesterId: null };
    await assertSucceeds(updateDoc(tchat("bob", AB), { blockedByUsers: arrayUnion("bob"), ...reset }));
    await assertSucceeds(updateDoc(tchat("bob", AB), { blockedByUsers: arrayRemove("bob"), ...reset }));
  });
  test("alice supprime son dernier message pour elle (deletedMessageHistory)", async () => {
    await assertSucceeds(updateDoc(tchat("alice", AB), {
      "deletedMessageHistory.alice": { lastMessage: null, mostRecentDeletedMessageId: "m1", mostRecentDeletedMessageDate: Timestamp.now() },
    }));
  });
  test("eve ne met pas à jour la conversation d'alice et bob, ni ne s'y ajoute", async () => {
    await assertFails(updateDoc(tchat("eve", AB), { lastMessageSeenBy: arrayUnion("eve") }));
    await assertFails(updateDoc(tchat("eve", AB), { participants: arrayUnion("eve") }));
  });
  test("alice n'ajoute pas eve, ne retire pas bob, ne le remplace pas", async () => {
    await assertFails(updateDoc(tchat("alice", AB), { participants: arrayUnion("eve") }));
    await assertFails(updateDoc(tchat("alice", AB), { participants: arrayRemove("bob") }));
    await assertFails(updateDoc(tchat("alice", AB), { participants: ["alice", "eve"] }));
    await assertFails(updateDoc(tchat("alice", AB), { participants: ["alice", "alice"] }));
  });
});

describe("messages : envoi, mises à jour de kosmos_chat, expéditeur figé", () => {
  test("alice envoie un message (sendMessage)", async () => {
    await assertSucceeds(setDoc(msg("alice", AB, "m1"), message(AB, "alice")));
  });
  test("alice n'envoie pas de message au nom de bob", async () => {
    await assertFails(setDoc(msg("alice", AB, "m2"), message(AB, "bob")));
  });
  test("texte de plus de 2000 caractères : refusé", async () => {
    await assertFails(setDoc(msg("alice", AB, "m-long"), message(AB, "alice", { content: "a".repeat(2001) })));
  });
  test("eve n'écrit ni ne lit dans la conversation d'alice et bob", async () => {
    await assertFails(setDoc(msg("eve", AB, "m3"), message(AB, "eve")));
    await assertFails(getDocs(collection(c.fs("eve"), "tchat", AB, "messages")));
  });
  test("bob lit les messages", async () => {
    await assertSucceeds(getDocs(collection(c.fs("bob"), "tchat", AB, "messages")));
  });
  test("bob marque lu, réagit, marque un vocal écouté, supprime pour lui", async () => {
    await assertSucceeds(updateDoc(msg("bob", AB, "m1"), { seenBy: arrayUnion("bob"), readBy: arrayUnion("bob") }));
    await assertSucceeds(updateDoc(msg("bob", AB, "m1"), { reactions: [{ emoji: "👍", userIds: ["bob"] }] }));
    await assertSucceeds(updateDoc(msg("bob", AB, "m1"), { "metadata.playedBy": arrayUnion("bob") }));
    await assertSucceeds(updateDoc(msg("bob", AB, "m1"), { deleteBy: arrayUnion("bob") }));
  });
  test("alice réécrit le message entier après l'envoi d'un fichier (update(model.toJson()))", async () => {
    const stored = (await getDoc(msg("alice", AB, "m1"))).data();
    await assertSucceeds(updateDoc(msg("alice", AB, "m1"), { ...stored, id: "m1", media: [{ id: "media", mediaUrl: "https://x/p.jpg", mediaType: "image" }] }));
  });
  test("l'expéditeur ne change pas : ni bob, ni alice, ni effacement", async () => {
    await assertFails(updateDoc(msg("bob", AB, "m1"), { senderId: "bob" }));
    await assertFails(updateDoc(msg("alice", AB, "m1"), { senderId: "bob" }));
    await assertFails(updateDoc(msg("alice", AB, "m1"), { senderId: deleteField() }));
  });
  test("le texte et le type ne changent pas après l'envoi (modération à la création)", async () => {
    await assertFails(updateDoc(msg("alice", AB, "m1"), { content: "Autre texte" }));
    await assertFails(updateDoc(msg("alice", AB, "m1"), { messageType: "image" }));
  });
  test("eve ne modifie ni ne supprime un message d'alice et bob", async () => {
    await assertFails(updateDoc(msg("eve", AB, "m1"), { readBy: arrayUnion("eve") }));
    await assertFails(deleteDoc(msg("eve", AB, "m1")));
  });
  test("alice supprime son message pour tout le monde", async () => {
    await assertSucceeds(deleteDoc(msg("alice", AB, "m1")));
  });
});

describe("suppression de la conversation", () => {
  test("eve ne supprime pas la conversation d'alice et bob", async () => {
    await assertFails(deleteDoc(tchat("eve", AB)));
  });
  test("carol supprime sa conversation avec alice", async () => {
    await assertSucceeds(deleteDoc(tchat("carol", AC)));
  });
});
