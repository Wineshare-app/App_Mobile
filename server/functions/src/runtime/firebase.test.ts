import { test } from "node:test";
import * as assert from "node:assert/strict";
import { logger } from "./firebase";

test("logger : les quatre méthodes masquent leurs arguments avant firebase-functions/logger (vrai journal, sorties captées)", (t) => {
  const written: string[] = [];
  // log et info partent sur stdout, warn et error sur stderr.
  for (const stream of [process.stdout, process.stderr]) t.mock.method(stream, "write", (chunk: unknown) => (written.push(String(chunk)), true));
  try {
    for (const method of ["log", "info", "warn", "error"] as const) logger[method]("lien ?oobCode=SECRET123&apiKey=x", { token: "SECRET456" });
  } finally {
    t.mock.restoreAll();
  }
  const lines = written.filter((line) => line.includes("oobCode=[masqué]"));
  assert.equal(lines.length, 4, written.join(""));
  assert.deepEqual(lines.map((line) => JSON.parse(line).severity), ["INFO", "INFO", "WARNING", "ERROR"]);
  assert.ok(!written.join("").includes("SECRET"), written.join(""));
});
