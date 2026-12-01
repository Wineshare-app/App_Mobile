/** Nom en minuscules et sans accents, pour `nameNormalized` (même résultat que l'app pro sur les noms courants : « Le Barav » → « le barav »). */
export const normalizeName = (name: string): string =>
    name.trim().normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase();

/** Tags d'article : chaînes nettoyées (espaces réduits), majuscule initiale, sans vide ni doublon de casse. */
export const normalizeTags = (tags: unknown): string[] => {
    if (!Array.isArray(tags)) return [];
    const seen = new Set<string>();
    const result: string[] = [];
    for (const tag of tags) {
        if (typeof tag !== "string") continue;
        const clean = tag.trim().replace(/\s+/g, " ");
        if (clean === "") continue;
        const key = clean.toLowerCase();
        if (seen.has(key)) continue;
        seen.add(key);
        result.push(clean.charAt(0).toUpperCase() + clean.slice(1));
    }
    return result;
};
