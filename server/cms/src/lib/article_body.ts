/** Balises que l'app sait rendre (`articleSpans`, client) : `<p>`, `<br>`, `<b>`, `<strong>`. Tout le reste s'afficherait en clair ou casserait la mise en page. */
const ALLOWED = ["p", "br", "b", "strong"];
const VOID = new Set(["br"]);
const TAG = /<(\/?)([a-zA-Z][a-zA-Z0-9]*)([^>]*)>/g;

/** `null` si le HTML est acceptable, sinon le message (en français) à montrer à l'éditeur. */
export function checkArticleBody(html: string): string | null {
    if (html.trim() === "") return "Le texte de l'article est vide.";
    const open: string[] = [];
    for (const [, closing, rawName, rawAttrs] of html.matchAll(TAG)) {
        const name = rawName.toLowerCase();
        if (!ALLOWED.includes(name)) return `Balise <${name}> non prise en charge (autorisées : ${ALLOWED.map((t) => `<${t}>`).join(", ")}).`;
        if (closing === "") {
            if (rawAttrs.replace(/\/\s*$/, "").trim() !== "") return `La balise <${name}> ne peut pas porter d'attribut.`;
            if (!VOID.has(name)) open.push(name);
        } else if (VOID.has(name) || open.pop() !== name) {
            return `Balises mal imbriquées autour de </${name}>.`;
        }
    }
    return open.length === 0 ? null : `Balise <${open[open.length - 1]}> non fermée.`;
}
