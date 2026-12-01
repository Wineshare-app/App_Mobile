import { describe, test } from "node:test";
import * as assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
    parseWineCsv, WINE_CSV_HEADERS, WINE_CSV_MAX_BYTES, WINE_CSV_MAX_ROWS, WINE_CSV_MAX_TEXT, wineCsvCanImport,
} from "./wine_csv.ts";

const H = "Intitulé;Prix au verre;Prix bouteille;Région;Pays;Appellation";
const enc = (s: string) => new TextEncoder().encode(s);
const p = (s: string) => parseWineCsv(enc(s));
/** Texte tel qu'Excel Windows l'enregistre : un octet par caractère (Windows-1252). */
const win = (s: string) => Uint8Array.from([...s].map((c) => {
    const n = c.codePointAt(0)!;
    return n === 0x20ac ? 0x80 : n === 0x153 ? 0x9c : n === 0x2019 ? 0x92 : n;
}));
const latin1 = (s: string) => Uint8Array.from([...s].map((c) => c.charCodeAt(0)));

describe("séparateurs et syntaxe", () => {
    test("point-virgule, virgule et tabulation", () => {
        for (const sep of [";", ",", "\t"]) {
            const r = p(`Intitulé${sep} Prix au verre${sep}Prix bouteille${sep}Région\nMargaux${sep}12${sep}${sep}Bordeaux`);
            assert.equal(r.failure, null, `sep "${sep}"`);
            assert.equal(r.wines[0].name, "Margaux");
            assert.equal(r.wines[0].glassPrice, 12);
            assert.equal(r.wines[0].region, "Bordeaux, France");
        }
    });

    test("guillemets, guillemets doublés, séparateur dans un champ", () => {
        const r = p(`${H}\n"Le ""Grand"" Vin; rouge";12;;"Bordeaux";FR;"AOC; Margaux"`);
        assert.equal(r.wines[0].name, 'Le "Grand" Vin; rouge');
        assert.equal(r.wines[0].appellation, "AOC; Margaux");
    });

    test("saut de ligne dans un champ : les numéros de ligne suivent", () => {
        const r = p(`${H}\n"Vin\nsur deux lignes";12;;Bordeaux\n;;;Loire`);
        assert.equal(r.wines[0].name, "Vin\nsur deux lignes");
        assert.deepEqual(r.issues, [[4, "name"]]);
    });

    test("fins de ligne CR, LF et CRLF", () => {
        const r = p(`${H}\r\nA;1;;X\rB;2;;Y\nC;3;;Z\r\n`);
        assert.deepEqual(r.wines.map((w) => w.name), ["A", "B", "C"]);
    });

    test("lignes vides ignorées, numéros physiques conservés", () => {
        const r = p(`${H}\n\n;;;;;\nA;;;Bordeaux\n`);
        assert.deepEqual(r.issues, [[4, "prices"]]);
        assert.deepEqual(r.wines, []);
    });
});

describe("décodage", () => {
    test("BOM UTF-8 retiré", () => {
        const r = parseWineCsv(Uint8Array.from([0xef, 0xbb, 0xbf, ...enc(`${H}\nA;1;;X`)]));
        assert.equal(r.failure, null);
        assert.equal(r.wines[0].name, "A");
    });

    test("latin1 (Excel) quand UTF-8 est invalide", () => {
        const r = parseWineCsv(latin1(`${H}\nChâteau Léoville;12;;Médoc`));
        assert.equal(r.wines[0].name, "Château Léoville");
        assert.equal(r.wines[0].region, "Médoc, France");
    });
});

describe("robustesse", () => {
    test("Windows-1252 : « € » en 0x80 dans un prix", () => {
        const r = parseWineCsv(win(`${H}\nA;12,50 €;;X`));
        assert.equal(r.failure, null);
        assert.deepEqual(r.issues, []);
        assert.equal(r.wines[0].glassPrice, 12.5);
    });

    test("Windows-1252 : « œ » (0x9C) et « ’ » (0x92) dans un intitulé", () => {
        const r = parseWineCsv(win(`${H}\nCœur de Côte d’Or;1;;X`));
        assert.equal(r.wines[0].name, "Cœur de Côte d’Or");
    });

    test("Windows-1252 : les 32 octets 0x80-0x9F ont chacun un caractère", () => {
        const bytes: number[] = [...latin1(`${H}\nA`)];
        for (let b = 0x80; b <= 0x9f; b++) bytes.push(b);
        bytes.push(...latin1("B;1;;X"));
        const name = parseWineCsv(Uint8Array.from(bytes)).wines[0].name;
        assert.equal(name.length, 34);
        assert.equal(name[1], "€");
        assert.equal(name[29], "œ");
        assert.equal(name[32], "Ÿ");
    });

    test("ligne plus longue que l'en-tête (« 6,50 » sans guillemets) : motif columns, aucun vin", () => {
        const r = p("Intitulé,Prix au verre,Prix bouteille,Région,Pays,Appellation\nChablis,6,50,32,00,Bourgogne,France,Chablis");
        assert.deepEqual(r.issues, [[2, "columns"]]);
        assert.deepEqual(r.wines, []);
    });

    test("séparateurs en trop (champs vides) : la ligne reste valide", () => {
        const r = p(`${H}\nA;1;;X;;;;;`);
        assert.deepEqual(r.issues, []);
        assert.equal(r.wines[0].name, "A");
    });

    test("guillemet au milieu d'un champ : ordinaire, les lignes suivantes sont lues", () => {
        const r = p(`${H}\nVin 75cl 3";10;;Bordeaux\nA;1;;X\nB;2;;Y`);
        assert.deepEqual(r.issues, []);
        assert.deepEqual(r.wines.map((w) => w.name), ['Vin 75cl 3"', "A", "B"]);
    });

    test("espace avant le guillemet ouvrant : le champ entre guillemets est gardé entier", () => {
        const r = p('Intitulé,Région,Prix au verre\nChablis, "Bourgogne, France", 12');
        assert.equal(r.wines[0].region, "Bourgogne, France, France");
        assert.equal(r.wines[0].glassPrice, 12);
    });

    test("longueur : 200 caractères passent, 201 sont refusés (intitulé, région, appellation)", () => {
        const ok = "a".repeat(WINE_CSV_MAX_TEXT), long = "a".repeat(WINE_CSV_MAX_TEXT + 1);
        const r = p(`${H}\n${ok};1;;X\n${long};1;;X\nA;1;;${long}\nA;1;;X;;${long}`);
        assert.deepEqual(r.wines.map((w) => w.name), [ok]);
        assert.deepEqual(r.issues, [[3, "length"], [4, "length"], [5, "length"]]);
    });

    test("longueur : la région compte le pays inconnu ajouté", () => {
        const r = p(`${H}\nA;1;;${"a".repeat(195)};Géorgie`);
        assert.deepEqual(r.issues, [[2, "length"]]);
    });

    test("ordre des motifs : columns avant length avant name", () => {
        const long = "a".repeat(WINE_CSV_MAX_TEXT + 1);
        const r = p(`${H}\n;1;;X;;;extra\n${long};;;`);
        assert.deepEqual(r.issues, [[2, "columns"], [3, "length"]]);
    });

    test("prix NaN, Infinity, 1e999 : motif price", () => {
        const r = p(`${H}\nA;NaN;;X\nB;;Infinity;X\nC;1e999;;X`);
        assert.deepEqual(r.issues, [[2, "price"], [3, "price"], [4, "price"]]);
    });
});

describe("en-tête", () => {
    test("ordre libre, casse, accents, colonnes inconnues ignorées", () => {
        const r = p("REGION;intitule;Couleur;PRIX BOUTEILLE\nBordeaux;Margaux;rouge;60");
        assert.equal(r.failure, null);
        assert.equal(r.wines[0].name, "Margaux");
        assert.equal(r.wines[0].bottlePrice, 60);
        assert.equal(r.wines[0].glassPrice, null);
    });

    test("colonnes manquantes citées", () => {
        const r = p("Intitulé;Prix bouteille\nA;1");
        assert.equal(r.failure, "missingColumns");
        assert.deepEqual(r.missingColumns, ["Région"]);
        assert.equal(wineCsvCanImport(r), false);
    });

    test("aucune colonne de prix : les deux citées", () => {
        const r = p("Intitulé;Région\nA;B");
        assert.deepEqual(r.missingColumns, ["Prix au verre", "Prix bouteille"]);
    });
});

describe("valeurs", () => {
    test("nettoyage des prix", () => {
        const w = p(`${H}\nA;12,50 €;1 200 €;X`).wines[0];
        assert.equal(w.glassPrice, 12.5);
        assert.equal(w.bottlePrice, 1200);
        assert.equal(w.region, "X, France");
    });

    test("pays : défaut, code, nom, Autre, inconnu", () => {
        const c = (pays: string) => p(`${H}\nA;1;;Toscane;${pays}`).wines[0];
        assert.equal(c("").country, "FR");
        assert.equal(c("it").country, "IT");
        assert.equal(c("it").region, "Toscane, Italie");
        assert.equal(c("États-Unis").country, "US");
        assert.equal(c("etats unis").country, "US");
        assert.equal(c("Autre").country, "");
        assert.equal(c("Autre").region, "Toscane");
        const u = c("Géorgie");
        assert.equal(u.country, "");
        assert.equal(u.region, "Toscane, Géorgie");
    });
});

describe("motifs", () => {
    test("un motif par ligne en défaut, le premier trouvé", () => {
        const r = p(`${H}\n;1;;X\nA;1;;\nA;;;X\nA;abc;;X\nA;0;;X\nA;1;;X`);
        assert.deepEqual(r.issues, [[2, "name"], [3, "region"], [4, "prices"], [5, "price"], [6, "price"]]);
        assert.equal(r.wines.length, 1);
        assert.equal(wineCsvCanImport(r), false);
    });

    test("fichier valide : importable, ordre conservé", () => {
        const r = p(`${H}\nA;1;;X\nB;;2;Y`);
        assert.equal(wineCsvCanImport(r), true);
        assert.deepEqual(r.wines.map((w) => w.name), ["A", "B"]);
        assert.deepEqual(r.wines[1], { name: "B", region: "Y, France", appellation: "", country: "FR", glassPrice: null, bottlePrice: 2 });
    });
});

describe("refus", () => {
    test("vide, blanc, null, trop gros", () => {
        assert.equal(parseWineCsv(new Uint8Array()).failure, "empty");
        assert.equal(p(" \n\n ").failure, "empty");
        assert.equal(parseWineCsv(null).failure, "tooLarge");
        assert.equal(parseWineCsv(new Uint8Array(WINE_CSV_MAX_BYTES + 1).fill(65)).failure, "tooLarge");
    });

    test("plafond de lignes et aucune ligne", () => {
        const rows = (n: number) => Array.from({ length: n }, (_, i) => `V${i};1;;X`).join("\n");
        assert.equal(p(`${H}\n${rows(WINE_CSV_MAX_ROWS)}`).failure, null);
        assert.equal(p(`${H}\n${rows(WINE_CSV_MAX_ROWS + 1)}`).failure, "tooManyRows");
        assert.equal(p(H).failure, "noRows");
        assert.equal(p(`${H}\n;;;;;`).failure, "noRows");
    });
});

describe("fichier modèle", () => {
    test("présent dans cms/public, servi à la racine du site", () => {
        const bytes = readFileSync(new URL("../../public/modele-carte-des-vins.csv", import.meta.url));
        assert.ok(bytes.length > 3);
    });

    test("BOM, en-tête exact, noRows sans colonne manquante", () => {
        const bytes = readFileSync(new URL("../../public/modele-carte-des-vins.csv", import.meta.url));
        assert.deepEqual([...bytes.subarray(0, 3)], [0xef, 0xbb, 0xbf]);
        assert.equal(bytes.subarray(3).toString("utf8"), `${WINE_CSV_HEADERS.join(";")}\r\n`);
        const r = parseWineCsv(new Uint8Array(bytes));
        assert.equal(r.failure, "noRows");
        assert.deepEqual(r.missingColumns, []);
    });
});
