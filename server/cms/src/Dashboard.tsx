import { useEffect, useState } from "react";
import type { FirebaseApp } from "firebase/app";
import { collection, getCountFromServer, getFirestore, query, Timestamp, where, type Firestore, type Query } from "firebase/firestore";
import { useNavigationController } from "@firecms/core";
import { Button, CircularProgress, Typography } from "@firecms/ui";
import { useNavigate } from "react-router-dom";

interface Stat {
    key: string;
    label: string;
    /** Requête de comptage (agrégation `count()` : aucun document n'est téléchargé). */
    query: (db: Firestore) => Query;
    /** Identifiant de la collection du CMS vers laquelle mène la carte, s'il y en a une. */
    collectionId?: string;
}

const col = (name: string, ...w: ReturnType<typeof where>[]) => (db: Firestore) => query(collection(db, name), ...w);

const SECTIONS: { title: string; stats: Stat[] }[] = [
    {
        title: "Comptes",
        stats: [
            { key: "users", label: "Comptes", query: col("users"), collectionId: "users" },
            { key: "clients", label: "Utilisateurs", query: col("users", where("userType", "==", "client")), collectionId: "users" },
            { key: "pros", label: "Professionnels", query: col("users", where("userType", "==", "pro")), collectionId: "users" },
        ],
    },
    {
        title: "Établissements",
        stats: [
            { key: "establishments", label: "Établissements", query: col("establishments"), collectionId: "all_establishments" },
            { key: "partners", label: "Partenaires", query: col("establishments", where("partner", "==", true)), collectionId: "partner_establishments" },
            { key: "premium", label: "Premium (abonnés)", query: col("establishments", where("premium", "==", true)), collectionId: "all_establishments" },
        ],
    },
    {
        title: "Contenu et activité",
        stats: [
            { key: "upcoming", label: "Évènements à venir", query: (db) => query(collection(db, "events"), where("startAt", ">=", Timestamp.now())), collectionId: "partner_events" },
            { key: "articles", label: "Articles du blog", query: col("articles"), collectionId: "articles" },
            { key: "posts", label: "Publications", query: col("posts") },
        ],
    },
];

type Counts = Record<string, number | "error" | undefined>;

/** Page d'accueil du back-office : chiffres clés en direct, chacun mène à sa liste. */
export function Dashboard({ firebaseApp }: { firebaseApp: FirebaseApp }) {
    const navigation = useNavigationController();
    const navigate = useNavigate();
    const [counts, setCounts] = useState<Counts>({});

    useEffect(() => {
        const db = getFirestore(firebaseApp);
        let cancelled = false;
        for (const { key, query: build } of SECTIONS.flatMap((s) => s.stats)) {
            getCountFromServer(build(db))
                .then((snap) => !cancelled && setCounts((c) => ({ ...c, [key]: snap.data().count })))
                .catch((e) => {
                    console.error(`tableau de bord : ${key}`, e);
                    if (!cancelled) setCounts((c) => ({ ...c, [key]: "error" }));
                });
        }
        return () => { cancelled = true; };
    }, [firebaseApp]);

    return (
        <div className="w-full max-w-5xl mx-auto p-6 flex flex-col gap-8">
            <Typography variant="h4">Tableau de bord</Typography>
            {SECTIONS.map((section) => (
                <section key={section.title} className="flex flex-col gap-3">
                    <Typography variant="h6" color="secondary">{section.title}</Typography>
                    <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
                        {section.stats.map((stat) => {
                            const value = counts[stat.key];
                            return (
                                <div key={stat.key} className="rounded-lg border border-surface-200 dark:border-surface-700 p-4 flex flex-col gap-2 bg-white dark:bg-surface-950">
                                    <Typography variant="caption" color="secondary">{stat.label}</Typography>
                                    <div className="h-10 flex items-center" data-testid={`stat-${stat.key}`}>
                                        {value === undefined ? <CircularProgress size="small"/>
                                            : value === "error" ? <Typography variant="body2" color="error">indisponible</Typography>
                                            : <Typography variant="h4">{value}</Typography>}
                                    </div>
                                    {stat.collectionId && (
                                        <Button variant="text" size="small" onClick={() => navigate(navigation.buildUrlCollectionPath(stat.collectionId!))}>
                                            Ouvrir la liste
                                        </Button>
                                    )}
                                </div>
                            );
                        })}
                    </div>
                </section>
            ))}
        </div>
    );
}
