// Règles Realtime Database (database.rules.json) : seul `tchat/status/{conversation}/{uid}` est utilisé, l'état en direct
// d'un participant (en ligne, en train d'écrire…), écrit par kosmos_chat. Lancement : npm test (dans rules-tests/).
import { after, before, beforeEach, describe, test } from "node:test";
import { assertFails, assertSucceeds } from "@firebase/rules-unit-testing";
import { get, ref, remove, set, update } from "firebase/database";
import { clients, testEnv } from "./helpers.mjs";

let env, c;
const AB = "alice_bob";

before(async () => {
  env = await testEnv({ database: true });
  c = clients(env);
});

after(async () => {
  await env?.cleanup();
});

beforeEach(async () => {
  await env.clearDatabase();
  await env.withSecurityRulesDisabled(async (ctx) => {
    await set(ref(ctx.database(), `tchat/status/${AB}`), { alice: "online", bob: "typing" });
  });
});

describe("tchat/status", () => {
  test("un participant écrit son propre état dans la conversation", async () => {
    await assertSucceeds(set(ref(c.db("alice"), `tchat/status/${AB}/alice`), "typing"));
    await assertSucceeds(set(ref(c.db("bob"), `tchat/status/${AB}/bob`), "offline"));
  });
  test("un participant efface son propre état", async () => {
    await assertSucceeds(remove(ref(c.db("alice"), `tchat/status/${AB}/alice`)));
  });
  test("un participant lit l'état de la conversation", async () => {
    await assertSucceeds(get(ref(c.db("alice"), `tchat/status/${AB}`)));
    await assertSucceeds(get(ref(c.db("bob"), `tchat/status/${AB}/alice`)));
  });
  test("personne n'écrit l'état d'un autre compte", async () => {
    await assertFails(set(ref(c.db("alice"), `tchat/status/${AB}/bob`), "offline"));
    await assertFails(remove(ref(c.db("alice"), `tchat/status/${AB}/bob`)));
  });
  test("pas d'écriture dans une conversation dont l'id ne contient pas son uid", async () => {
    await assertFails(set(ref(c.db("eve"), `tchat/status/${AB}/eve`), "typing"));
    await assertFails(set(ref(c.db("alice"), "tchat/status/bob_carol/alice"), "typing"));
  });
  test("pas d'écriture au-dessus de son propre état", async () => {
    await assertFails(set(ref(c.db("alice"), `tchat/status/${AB}`), { alice: "online" }));
    await assertFails(update(ref(c.db("alice"), `tchat/status/${AB}`), { alice: "online", bob: "offline" }));
    await assertFails(set(ref(c.db("alice"), "tchat/status"), null));
  });
  test("sans connexion : ni lecture ni écriture", async () => {
    await assertFails(get(ref(c.db(null), `tchat/status/${AB}`)));
    await assertFails(set(ref(c.db(null), `tchat/status/${AB}/alice`), "typing"));
  });
});

describe("le reste de la base", () => {
  test("ni la racine, ni un autre nœud ne sont lisibles ou modifiables", async () => {
    await assertFails(get(ref(c.db("alice"), "/")));
    await assertFails(get(ref(c.db("alice"), "tchat")));
    await assertFails(set(ref(c.db("alice"), "autre/x"), 1));
    await assertFails(set(ref(c.db("alice"), "/"), null));
  });
});
