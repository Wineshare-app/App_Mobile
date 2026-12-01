import { test } from "node:test";
import * as assert from "node:assert/strict";
import * as fs from "fs";
import * as path from "path";
import { mailIdentity } from "./mail_identity";
import { wrapEmailLayout } from "../template/_email_layout";

const config = (c: unknown) => c as Parameters<typeof mailIdentity>[0];

test("expéditeur, réponse, destinataire de contact et nom de l'app lus dans app_config/metadata", () => {
  const id = mailIdentity(config({
    appName: "WineShare",
    contactEmail: "contact@wineshare.example",
    mail: { from: "noreply@wineshare.example", fromName: "L'équipe WineShare", replyTo: "support@wineshare.example" },
  }));
  assert.deepEqual(id, {
    appName: "WineShare",
    fromEmail: "noreply@wineshare.example",
    fromName: "L'équipe WineShare",
    replyToEmail: "support@wineshare.example",
    replyToName: "WineShare",
    contactEmail: "contact@wineshare.example",
  });
});

test("valeurs manquantes : replis à l'intérieur de la configuration du projet", () => {
  const id = mailIdentity(config({ mail: { from: "noreply@wineshare.example" } }));
  assert.equal(id.appName, "WineShare");
  assert.equal(id.fromName, "WineShare");
  assert.equal(id.replyToEmail, "noreply@wineshare.example");
  assert.equal(id.contactEmail, "noreply@wineshare.example");
  assert.equal(mailIdentity(config({ contactEmail: "contact@wineshare.example" })).fromEmail, "contact@wineshare.example");
});

test("aucune adresse configurée : erreur explicite, jamais une adresse inventée", () => {
  assert.throws(() => mailIdentity(config({ appName: "WineShare" })), /app_config\/metadata/);
  assert.throws(() => mailIdentity(undefined), /app_config\/metadata/);
  assert.throws(() => mailIdentity(config({ mail: { from: "   " } })), /app_config\/metadata/);
});

test("aucune adresse e-mail en dur ni valeur de remplissage dans le code des fonctions", () => {
  const SRC = path.resolve(__dirname, "../../src");
  const found: string[] = [];
  const walk = (dir: string) => {
    for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
      const p = path.join(dir, e.name);
      if (e.isDirectory()) walk(p);
      else if (e.name.endsWith(".ts") && !e.name.endsWith(".test.ts")) {
        const txt = fs.readFileSync(p, "utf8");
        // Adresses : seuls les comptes de service du projet (…@…gserviceaccount.com) peuvent figurer dans le code.
        const addresses = txt.match(/[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}\b/g) ?? [];
        for (const a of addresses) if (!a.endsWith("gserviceaccount.com")) found.push(`${path.relative(SRC, p)} : ${a}`);
        for (const rx of [/APP NAME/, /EMAIL@CONTACT/i, /"app_name"/, /"App Name"/, /Lorem ipsum/i]) {
          if (rx.test(txt)) found.push(`${path.relative(SRC, p)} : ${rx}`);
        }
      }
    }
  };
  walk(SRC);
  assert.deepEqual(found, []);
});

test("le pied des e-mails ne contient aucun texte de remplissage", () => {
  assert.ok(!/lorem/i.test(wrapEmailLayout("", "<p>contenu</p>")));
});
