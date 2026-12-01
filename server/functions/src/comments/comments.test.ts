import { test } from "node:test";
import * as assert from "node:assert/strict";
import { actorOf, commentNotifId, commentNotifs } from "../notifications/notifications";
import { isCommentEntry, notifiedUsers, replyCountAfterDelete, replyToOf } from "./comments";

test("replyCountAfterDelete : -1, jamais sous 0", () => {
  assert.equal(replyCountAfterDelete(5), 4);
  assert.equal(replyCountAfterDelete(1), 0);
  assert.equal(replyCountAfterDelete(0), 0);
  assert.equal(replyCountAfterDelete(-3), 0);
});

test("replyCountAfterDelete : un compteur absent ou illisible vaut 0", () => {
  for (const v of [undefined, null, "3", NaN, Infinity, {}, []]) assert.equal(replyCountAfterDelete(v), 0, String(v));
});

test("replyToOf : l'id du commentaire parent d'une réponse, sinon undefined", () => {
  assert.equal(replyToOf({ metadata: { replyTo: { commentId: "c1", name: "Bob" } } }), "c1");
  for (const data of [undefined, null, {}, { metadata: null }, { metadata: {} }, { metadata: { replyTo: null } }, { metadata: { replyTo: {} } }, { metadata: { replyTo: { commentId: "" } } }, { metadata: { replyTo: { commentId: 7 } } }]) {
    assert.equal(replyToOf(data), undefined, JSON.stringify(data));
  }
});

test("replyToOf : un id qui n'est pas un identifiant simple est ignoré (le client écrit `metadata` librement ; un « / » fait échouer le chemin Firestore, donc le rejeu)", () => {
  for (const commentId of ["a/b", "a/b/c/d", "..", "a b", "x".repeat(129), "é", "a\nb"]) {
    assert.equal(replyToOf({ metadata: { replyTo: { commentId } } }), undefined, JSON.stringify(commentId));
  }
  assert.equal(replyToOf({ metadata: { replyTo: { commentId: "Zx9-_k" } } }), "Zx9-_k");
});

test("isCommentEntry : l'entrée comment-{id} n'est retirée que si elle est bien celle de ce commentaire (l'id du commentaire est choisi par le client)", () => {
  const entry = { route: "/post/p1", actorId: "alice", type: "comment" };
  assert.equal(isCommentEntry(entry, "p1", "alice"), true);
  assert.equal(isCommentEntry(entry, "p2", "alice"), false, "autre publication");
  assert.equal(isCommentEntry(entry, "p1", "mallory"), false, "autre auteur");
  assert.equal(isCommentEntry(entry, "p1", undefined), false, "auteur illisible");
  assert.equal(isCommentEntry(entry, "p/1", "alice"), false, "publication sans route valide");
  for (const e of [undefined, null, {}, { route: "/post/p1" }, { actorId: "alice" }, { route: null, actorId: "alice" }]) {
    assert.equal(isCommentEntry(e, "p1", "alice"), false, JSON.stringify(e));
  }
});

test("notifiedUsers : l'auteur du post et l'auteur du commentaire parent, sans doublon", () => {
  assert.deepEqual(notifiedUsers({ postAuthorId: "owner", parentAuthorId: "bob" }), ["owner", "bob"]);
  assert.deepEqual(notifiedUsers({ postAuthorId: "owner", parentAuthorId: "owner" }), ["owner"]);
  assert.deepEqual(notifiedUsers({ postAuthorId: "owner", parentAuthorId: undefined }), ["owner"]);
  assert.deepEqual(notifiedUsers({ postAuthorId: undefined, parentAuthorId: "bob" }), ["bob"]);
});

test("notifiedUsers : un identifiant absent, vide ou illisible n'est pas un destinataire", () => {
  assert.deepEqual(notifiedUsers({ postAuthorId: undefined, parentAuthorId: undefined }), []);
  assert.deepEqual(notifiedUsers({ postAuthorId: "", parentAuthorId: null }), []);
  assert.deepEqual(notifiedUsers({ postAuthorId: 42, parentAuthorId: {} }), []);
});

test("couverture : tout destinataire d'une notification de commentaire est nettoyé, sous l'id que commentNotifs a écrit", () => {
  const actor = actorOf("alice", { firstname: "Alice" });
  const cases = [
    { postAuthorId: "owner", parentAuthorId: undefined },
    { postAuthorId: "owner", parentAuthorId: "bob" },
    { postAuthorId: "owner", parentAuthorId: "owner" },
    { postAuthorId: "alice", parentAuthorId: "bob" },
    { postAuthorId: "owner", parentAuthorId: "alice" },
    { postAuthorId: undefined, parentAuthorId: "bob" },
  ];
  for (const c of cases) {
    const sent = commentNotifs({ postId: "p1", commentId: "c9", actor, text: "Salut", ...c });
    const cleaned = notifiedUsers(c);
    for (const { to, notif } of sent) {
      assert.ok(cleaned.includes(to), `${JSON.stringify(c)} : ${to} reçoit une entrée mais n'est pas nettoyé`);
      assert.equal(notif.id, commentNotifId("c9"));
    }
  }
});
