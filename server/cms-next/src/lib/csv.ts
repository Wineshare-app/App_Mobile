/** Échappe une cellule CSV (RFC 4180) : guillemets si elle contient une virgule, un guillemet ou un saut de ligne. */
function escapeCell(value: unknown): string {
  const text = value instanceof Date ? value.toLocaleString("fr-FR")
    : value === null || value === undefined ? ""
    : Array.isArray(value) ? value.join(" / ")
    : String(value);
  return /[",\n]/.test(text) ? `"${text.replace(/"/g, '""')}"` : text;
}

/** Lignes → texte CSV, séparateur `;` (Excel francophone), en-têtes donnés par `columns`. */
export function rowsToCsv<T>(rows: T[], columns: { header: string; value: (row: T) => unknown }[]): string {
  const header = columns.map((c) => escapeCell(c.header)).join(";");
  const lines = rows.map((row) => columns.map((c) => escapeCell(c.value(row))).join(";"));
  return [header, ...lines].join("\r\n");
}

/** Déclenche le téléchargement d'un fichier texte (BOM UTF-8 : Excel lit les accents sans le demander). */
export function downloadCsv(filename: string, csv: string): void {
  const blob = new Blob([`﻿${csv}`], { type: "text/csv;charset=utf-8" });
  const url = URL.createObjectURL(blob);
  const link = document.createElement("a");
  link.href = url;
  link.download = filename;
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 10_000);
}
