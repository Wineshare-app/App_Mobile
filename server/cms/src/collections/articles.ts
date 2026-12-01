import { buildCollection } from "@firecms/core";
import { checkArticleBody } from "../lib/article_body.ts";
import { normalizeTags } from "../lib/normalize.ts";

export interface Article {
    title: string;
    tags?: string[];
    category: string;
    excerpt: string;
    body: string;
    image?: string;
    author: string;
    authorImage?: string;
    readingMinutes?: number;
    publishedAt?: Date;
}

/** articles/{id} : lus par l'app (50 derniers dont `publishedAt <= maintenant`), rendus par `articleSpans`. Écriture réservée aux administrateurs (règles). */
export const articlesCollection = buildCollection<Article>({
    id: "articles",
    path: "articles",
    name: "Articles du blog",
    singularName: "Article",
    icon: "article",
    group: "Contenu",
    customId: "optional",
    initialSort: ["publishedAt", "desc"],
    permissions: { read: true, create: true, edit: true, delete: true },
    properties: {
        title: { name: "Titre", dataType: "string", validation: { required: true, max: 140 } },
        category: { name: "Catégorie", dataType: "string", description: "Libre (ex. Conseils, Régions).", validation: { required: true } },
        tags: { name: "Tags", dataType: "array", of: { dataType: "string" }, description: "Mots-clés libres, plusieurs possibles. Ils servent au filtre du blog dans l'app." },
        excerpt: { name: "Résumé", dataType: "string", multiline: true, description: "Deux phrases au plus, affichées dans la liste.", validation: { required: true, max: 300 } },
        body: {
            name: "Texte", dataType: "string", multiline: true,
            description: "HTML simple : <p>, <br>, <b>, <strong> uniquement. Toute autre balise est refusée.",
            validation: { required: true },
        },
        image: {
            name: "Image", dataType: "string",
            storage: { storagePath: "articles", acceptedFiles: ["image/*"], maxSize: 5 * 1024 * 1024, storeUrl: true },
        },
        author: { name: "Auteur", dataType: "string", defaultValue: "Rédaction WineShare", validation: { required: true } },
        authorImage: {
            name: "Photo de l'auteur", dataType: "string",
            storage: { storagePath: "articles/authors", acceptedFiles: ["image/*"], maxSize: 2 * 1024 * 1024, storeUrl: true },
        },
        readingMinutes: { name: "Minutes de lecture", dataType: "number", validation: { integer: true, min: 1, max: 60 } },
        publishedAt: {
            name: "Publié le", dataType: "date", mode: "date_time",
            description: "Vide = publié maintenant. Une date future programme la publication (l'app ne montre que les articles déjà publiés).",
        },
    },
    callbacks: {
        onPreSave: ({ values }) => {
            const error = checkArticleBody(String(values.body ?? ""));
            if (error !== null) throw new Error(error);
            return { ...values, tags: normalizeTags(values.tags), publishedAt: values.publishedAt ?? new Date() };
        },
    },
});
