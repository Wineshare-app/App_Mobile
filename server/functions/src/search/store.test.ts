import { test } from "node:test";
import * as assert from "node:assert/strict";
import { algoliaWriter } from "./store";

// Garde-fou : avec une vraie clé dans l'environnement, ce test appellerait Algolia.
test("algoliaWriter : sans clé d'administration, une erreur claire et aucun appel réseau", { skip: process.env.ALGOLIA_ADMIN_KEY !== undefined }, async () => {
  await assert.rejects(algoliaWriter.save("wineshare_wines", { objectID: "w1" }), /ALGOLIA_ADMIN_KEY absent/);
  await assert.rejects(algoliaWriter.remove("wineshare_wines", "w1"), /ALGOLIA_ADMIN_KEY absent/);
});
