// Contenu du jeu de démonstration « La Vigne Bleue » : textes, distribution, dates relatives à `now`.
// Pur : aucune E/S. Les uid des comptes connectables sont des clés symboliques ('camille', 'hugo'),
// résolues par demo.mjs. Dates en objets Date (converties en Timestamp par demo.mjs).

export const EST_ID = "demo-la-vigne-bleue";
export const PARIS = "Europe/Paris";
export const ACCOUNTS = {
  hugo: { email: "hugo@lavignebleue.test", displayName: "Hugo Bertrand" },
  camille: { email: "camille.laurent@wineshare.test", displayName: "Camille Laurent" },
};
// Profils clients (Camille connectable ; les 4 autres sans compte Auth). `uid` fixe pour les profils d'appoint.
export const CLIENTS = {
  camille: { uid: null, first: "Camille", last: "Laurent", pseudo: "camille.laurent", email: ACCOUNTS.camille.email, avatar: "avatar-camille.jpg", createdDaysAgo: 92, vipBase: 50,
    bio: "Parisienne, curieuse de tout ce qui se boit avec modération. J'adore découvrir de petits vignerons." },
  lea: { uid: "demo-lea", first: "Léa", last: "Fontaine", pseudo: "lea.fontaine", email: "lea.fontaine@wineshare.invalid", avatar: "avatar-lea.jpg", createdDaysAgo: 80, vipBase: 0,
    bio: "Rosé de piscine le jour, rouge de garrigue le soir." },
  thomas: { uid: "demo-thomas", first: "Thomas", last: "Girard", pseudo: "thomas.girard", email: "thomas.girard@wineshare.invalid", avatar: "avatar-thomas.jpg", createdDaysAgo: 75, vipBase: 0,
    bio: "Amateur de vins du Rhône et de bonnes tablées." },
  ines: { uid: "demo-ines", first: "Inès", last: "Morel", pseudo: "ines.morel", email: "ines.morel@wineshare.invalid", avatar: "avatar-ines.jpg", createdDaysAgo: 40, vipBase: 0,
    bio: "Je débute en dégustation, je note tout dans mon carnet." },
  julien: { uid: "demo-julien", first: "Julien", last: "Besson", pseudo: "julien.besson", email: "julien.besson@wineshare.invalid", avatar: "avatar-julien.jpg", createdDaysAgo: 60, vipBase: 0,
    bio: "Sommelier amateur, toujours un Bandol en cave." },
};
export const HUGO = { first: "Hugo", last: "Bertrand", phone: "+33639980101", pseudo: "La Vigne Bleue", logo: "avatar-hugo.jpg" };

export const PHOTO_NAMES = [
  ...["camille", "hugo", "lea", "thomas", "ines", "julien"].map((n) => `avatar-${n}.jpg`),
  ...[1, 2, 3, 4].map((n) => `bar-${n}.jpg`),
  ...[1, 2, 3, 4, 5, 6, 7, 8].map((n) => `vin-${n}.jpg`),
  ...Array.from({ length: 10 }, (_, i) => `post-${String(i + 1).padStart(2, "0")}.jpg`),
  ...[1, 2, 3].map((n) => `evenement-${n}.jpg`),
  ...[1, 2].map((n) => `promo-${n}.jpg`),
  ...[1, 2, 3].map((n) => `article-${n}.jpg`),
];

// --- Dates (heure de Paris) ---
const tzOffsetMs = (d) => {
  const p = Object.fromEntries(new Intl.DateTimeFormat("en-US", { timeZone: PARIS, hourCycle: "h23", year: "numeric", month: "2-digit", day: "2-digit",
    hour: "2-digit", minute: "2-digit", second: "2-digit" }).formatToParts(d).map((x) => [x.type, x.value]));
  return Date.UTC(+p.year, +p.month - 1, +p.day, +p.hour, +p.minute, +p.second) - Math.floor(d.getTime() / 1000) * 1000;
};
export const parisYmd = (d) => new Intl.DateTimeFormat("en-CA", { timeZone: PARIS, year: "numeric", month: "2-digit", day: "2-digit" }).format(d);
export const addDays = (ymd, n) => { const [y, m, d] = ymd.split("-").map(Number); return new Date(Date.UTC(y, m - 1, d + n)).toISOString().slice(0, 10); };
export const parisTime = (ymd, h, mi = 0, s = 0) => {
  const [y, m, d] = ymd.split("-").map(Number);
  const naive = Date.UTC(y, m - 1, d, h, mi, s);
  return new Date(naive - tzOffsetMs(new Date(naive - tzOffsetMs(new Date(naive)))));
};
const dow = (ymd) => new Date(`${ymd}T12:00:00Z`).getUTCDay(); // 0 = dimanche
const nextDow = (today, wd, minAhead) => { let n = minAhead; while (dow(addDays(today, n)) !== wd) n++; return addDays(today, n); };
const MOIS = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre"];
const validityLabel = (ymd, nowYear) => {
  const [y, m, d] = ymd.split("-").map(Number);
  return `Valable jusqu'au ${d === 1 ? "1er" : d} ${MOIS[m - 1]}${y !== nowYear ? ` ${y}` : ""}`;
};
const rng = (seed) => () => ((seed = (seed * 1664525 + 1013904223) >>> 0) / 4294967296);

export const OPENING_HOURS = Object.fromEntries(["mon", "tue", "wed", "thu", "fri", "sat", "sun"].map((k) =>
  [k, ["mon", "sun"].includes(k) ? { closed: true } : { closed: false, open: 1020, close: 1470 }]));

export function build(now = new Date()) {
  const today = parisYmd(now);
  const at = (daysAgo, h, mi = 0) => parisTime(addDays(today, -daysAgo), h, mi);
  const hoursAfter = (d, h) => new Date(d.getTime() + h * 3600e3);

  const establishment = {
    name: "La Vigne Bleue", nameNormalized: "la vigne bleue", type: "bar",
    description: "Bar à vin niché rue de Bretagne, au cœur du Haut-Marais à Paris. Une carte courte de vins français choisis chez des vignerons indépendants, servis au verre ou à la bouteille, des planches à partager et une dégustation commentée chaque semaine.",
    tags: ["Vins au verre", "Convivial", "Dégustation", "Petite restauration"],
    address: "12 rue de Bretagne, 75003 Paris", postalCode: "75003", city: "Paris", region: "Île-de-France", department: "Paris", country: "France",
    location: { lat: 48.8632, lng: 2.3622 },
    images: ["bar-1.jpg", "bar-2.jpg", "bar-3.jpg", "bar-4.jpg"], // noms ; demo.mjs les remplace par des URL
    logo: HUGO.logo, openingHours: OPENING_HOURS, openUntil: "0h30",
    contactEmail: "contact@lavignebleue.test", contactPhone: "+33199000000", // 01 99 00 : tranche réservée aux numéros fictifs
    visible: true, premium: true, premiumUntil: null, founder: false, partner: false,
    createdAt: at(60, 10), updatedAt: now,
  };

  const W = (n, name, appellation, regionName, color, glassPrice, bottlePrice) =>
    ({ id: `demo-wine-${String(n).padStart(2, "0")}`, name, appellation, region: `${regionName}, France`, country: "FR", color, glassPrice, bottlePrice, image: `vin-${n}.jpg` });
  const wines = [
    W(1, "Clos des Oliviers", "Côtes de Provence AOC", "Provence", "rose", 6, 28),
    W(2, "Les Terrasses", "Bandol AOC", "Provence", "rouge", 9, 48),
    W(3, "Cuvée du Mistral", "Côtes du Rhône Villages AOC", "Vallée du Rhône", "rouge", 6.5, 32),
    W(4, "Grande Réserve", "Saint-Émilion Grand Cru AOC", "Bordeaux", "rouge", 12, 68),
    W(5, "Les Pierres Blanches", "Chablis AOC", "Bourgogne", "blanc", 8.5, 44),
    W(6, "Cuvée Aurore", "Sancerre AOC", "Vallée de la Loire", "blanc", 8, 42),
    W(7, "Blanc de Blancs Brut", "Champagne AOC", "Champagne", "petillant", 14, 75),
    W(8, "Les Collines de Bellet", "Bellet AOC", "Provence", "blanc", 9, 46),
  ];

  const evt = (n, wd, minAhead, [h1, m1], [h2, m2], extraDay, e) => {
    const day = nextDow(today, wd, minAhead);
    return { id: `demo-event-0${n}`, ...e, startAt: parisTime(day, h1, m1), endAt: parisTime(addDays(day, extraDay), h2, m2), image: `evenement-${n}.jpg` };
  };
  const events = [
    evt(1, 4, 3, [19, 0], [21, 30], 0, { title: "Soirée Bandol : trois millésimes en verticale", category: "degustation", capacity: 20,
      description: "Hugo ouvre trois millésimes d'un même domaine de Bandol pour comparer l'évolution du mourvèdre. Dégustation commentée, planche de charcuterie incluse." }),
    evt(2, 6, 9, [16, 0], [18, 0], 0, { title: "Atelier accords : fromages et vins blancs", category: "atelier", capacity: 16,
      description: "Cinq fromages de nos montagnes, cinq vins blancs à découvrir. On apprend à repérer les accords qui marchent, et ceux qui surprennent." }),
    evt(3, 5, 14, [20, 0], [0, 0], 1, { title: "Soirée jazz et vins nature", category: "soiree", capacity: 30,
      description: "Un trio jazz au comptoir, une sélection de vins nature au verre et des tapas de saison. Entrée libre, places limitées." }),
  ].map((e) => ({ ...e, registeredCount: e.id === "demo-event-01" ? 3 : 0, createdAt: at(12, 11), updatedAt: at(12, 11) }));

  const endDay = (n) => addDays(today, n);
  const promotions = [
    { id: "demo-promo-01", title: "-20 % sur les vins blancs", description: "20 % de remise sur les vins blancs de la carte, au verre comme à la bouteille : Chablis, Sancerre et Bellet.",
      discountType: "percent", discountValue: 20, minPurchase: 0, badge: "-20%", end: endDay(19), start: addDays(today, -4), image: "promo-1.jpg" },
    { id: "demo-promo-02", title: "5 € offerts sur la vente à emporter", description: "Pour toute bouteille à emporter, 5 € de remise dès 30 € d'achat. Hugo vous conseille volontiers.",
      discountType: "amount", discountValue: 5, minPurchase: 30, badge: "5 €", end: endDay(9), start: addDays(today, -2), image: "promo-2.jpg" },
  ].map(({ end, start, ...p }) => ({ ...p, startAt: parisTime(start, 0, 0, 0), validUntil: parisTime(end, 23, 59, 59), validityLabel: validityLabel(end, +today.slice(0, 4)), createdAt: at(4, 11), updatedAt: at(4, 11) }));

  // [id, auteur, vin, note de dégustation /5, note d'expérience 1..5, il y a n jours, heure, texte]
  const P = (n, author, wine, rating, est, daysAgo, hour, description) =>
    ({ id: `demo-post-${String(n).padStart(2, "0")}`, author, wineId: `demo-wine-${String(wine).padStart(2, "0")}`, rating, establishmentRating: est, createdAt: at(daysAgo, hour, 15), description, photo: `post-${String(n).padStart(2, "0")}.jpg` });
  const posts = [
    P(1, "camille", 2, 4.5, 5, 20, 20, "Bandol rouge puissant mais déjà soyeux : cassis, garrigue et une pointe de poivre. À décanter une heure, parfait avec la planche de charcuterie. Accueil adorable, on s'y sent tout de suite chez soi."),
    P(2, "camille", 8, 4, 5, 17, 19, "Découverte d'un Bellet blanc : fleurs blanches, agrumes confits et une belle tension en finale. Hugo m'a raconté les vignes sur les collines au-dessus de Nice, passionnant."),
    P(3, "lea", 1, 3.5, 4, 15, 18, "Rosé frais et croquant, fruits rouges et zeste de pamplemousse. Très bien à l'apéritif, un peu léger à mon goût pour accompagner un vrai repas. La terrasse est agréable."),
    P(4, "camille", 5, 4.5, 4, 12, 21, "Chablis droit et minéral : citron, pierre à fusil, une salinité qui appelle les huîtres. Un peu de monde le samedi soir, mais l'équipe gère très bien."),
    P(5, "thomas", 3, 4, 5, 10, 19, "Côtes-du-Rhône Villages généreux, épices douces et fruits noirs. Un très bon rapport qualité-prix au verre. Ambiance détendue, la carte change souvent."),
    P(6, "camille", 4, 5, 5, 8, 20, "Saint-Émilion grand cru d'une grande élégance : merlot rond, notes de cacao, tanins fondus. Un vrai moment, merci pour le conseil sur le service."),
    P(7, "ines", 6, 3.5, 3, 6, 20, "Sancerre vif, buis et agrumes, correct mais sans grande surprise. Service un peu long ce soir-là, l'endroit était complet."),
    P(8, "camille", 7, 4.5, 5, 4, 22, "Un blanc de blancs très fin, bulles serrées, brioche et citron vert. On l'a pris pour fêter une bonne nouvelle : l'ambiance de la cave y est pour beaucoup."),
    P(9, "julien", 2, 4, 4, 2, 19, "Bandol aux tanins serrés, il demande encore un peu de temps en cave. Belle matière et finale épicée, plutôt pour les amateurs de vins structurés."),
    P(10, "camille", 6, 4, 4, 1, 20, "Sancerre sur le fruit, pamplemousse et fleur de sureau, très digeste. Parfait avec le plateau de fromages de chèvre. On reviendra pour la soirée jazz."),
  ];
  const postById = Object.fromEntries(posts.map((p) => [p.id, p]));

  // Commentaires : [n, post, auteur, note|null, répond à (n)|null, heures après la publication (ou après le parent), texte]
  const C = (n, post, author, note, replyTo, h, text) => ({ id: `demo-c-${String(n).padStart(2, "0")}`, post: `demo-post-${String(post).padStart(2, "0")}`, author, note, replyTo: replyTo && `demo-c-${String(replyTo).padStart(2, "0")}`, h, text });
  const rawComments = [
    C(1, 1, "lea", 4, null, 3, "Le Bandol de la maison, une valeur sûre. J'adore l'accueil de Hugo."),
    C(2, 1, "thomas", 5, null, 6, "Je confirme, la garrigue est bluffante !"),
    C(3, 1, "camille", null, 1, 2, "Merci Léa, on y retourne ensemble ?"),
    C(4, 2, "thomas", 4, null, 4, "Il faut absolument que je goûte ce Bellet, une appellation trop rare."),
    C(5, 2, "camille", null, 4, 2, "Il est au verre en ce moment, fonce !"),
    C(6, 3, "camille", 4, null, 5, "Bien d'accord pour la terrasse, très agréable en fin de journée."),
    C(7, 3, "hugo", null, null, 20, "Merci Léa pour votre franchise. Nous avons une cuvée plus structurée à la carte, je vous la ferai goûter à votre prochaine visite."),
    C(8, 4, "julien", 5, null, 3, "Chablis et huîtres, le combo ultime."),
    C(9, 5, "camille", 4, null, 5, "Le rapport qualité-prix est top, je suis d'accord avec toi."),
    C(10, 5, "lea", null, 9, 3, "Même avis, on prendra une bouteille la prochaine fois."),
    C(11, 6, "lea", 5, null, 2, "Quelle belle photo ! Ça donne envie."),
    C(12, 6, "thomas", 5, null, 7, "Un des meilleurs vins de la carte, très bon choix."),
    C(13, 7, "camille", 3, null, 4, "Dommage pour l'attente, mais le lieu vaut le détour."),
    C(14, 7, "hugo", null, null, 18, "Merci Inès, vous avez raison : ce soir-là nous étions en sous-effectif. Nous avons renforcé l'équipe le week-end, revenez nous voir."),
    C(15, 8, "thomas", 5, null, 3, "Félicitations pour la bonne nouvelle !"),
    C(16, 8, "camille", null, 15, 2, "Merci Thomas !"),
    C(17, 9, "camille", 4, null, 6, "Je l'ai bu ici il y a trois semaines, il s'ouvre bien après une heure en carafe."),
    C(18, 10, "lea", 4, null, 2, "Chèvre et Sancerre, un grand classique."),
  ];
  const sendAtById = {};
  const comments = rawComments.map((c) => {
    const base = c.replyTo ? sendAtById[c.replyTo] : postById[c.post].createdAt;
    const sendAt = hoursAfter(base, c.h);
    sendAtById[c.id] = sendAt;
    return { ...c, sendAt, replyToName: c.replyTo && nameOf(rawComments.find((x) => x.id === c.replyTo).author) };
  });
  function nameOf(k) { return k === "hugo" ? "La Vigne Bleue" : `${CLIENTS[k].first} ${CLIENTS[k].last}`; }

  const likes = Object.entries({
    1: ["lea", "thomas", "ines", "julien"], 2: ["lea", "thomas"], 3: ["camille", "thomas"], 4: ["lea", "julien", "thomas"], 5: ["camille", "lea", "ines"],
    6: ["lea", "thomas", "ines", "julien"], 7: ["camille"], 8: ["lea", "thomas", "julien"], 9: ["camille", "lea"], 10: ["lea", "thomas", "ines"],
  }).flatMap(([n, users]) => users.map((user, i) => { const post = `demo-post-${String(n).padStart(2, "0")}`; return { post, user, createdAt: hoursAfter(postById[post].createdAt, 4 + i * 5) }; }));

  const friendships = [
    { from: "camille", to: "lea", status: "accepted", sentAt: at(70, 18), acceptedAt: at(69, 9) },
    { from: "camille", to: "thomas", status: "accepted", sentAt: at(60, 12), acceptedAt: at(60, 15) },
    { from: "ines", to: "camille", status: "pending", sentAt: at(1, 17) },
  ];
  const follows = [["camille", "lea"], ["camille", "thomas"], ["camille", "julien"], ["lea", "camille"], ["thomas", "camille"], ["ines", "camille"], ["julien", "lea"], ["julien", "camille"]];

  const reservations = [{ user: "camille", at: at(2, 10) }, { user: "lea", at: at(2, 12, 35) }, { user: "julien", at: at(1, 21) }].map((r) => ({ ...r, event: "demo-event-01" }));

  // Conversations : [auteur, texte, jours en arrière, heure, minute]
  const chatHugo = { a: "camille", b: "hugo", creator: "camille", seenByLast: ["hugo"], messages: [
    ["camille", "Bonjour, je voudrais réserver une table pour quatre personnes samedi soir, est-ce possible ?", 3, 17, 40],
    ["hugo", "Bonjour Camille ! Avec plaisir, pour quelle heure souhaitez-vous venir ?", 3, 17, 52],
    ["camille", "Vers 20 h si vous avez de la place. Nous serons quatre.", 3, 18, 3],
    ["hugo", "C'est noté pour 20 h, au nom de Laurent. Nous vous gardons une table près de la cave.", 3, 18, 10],
    ["camille", "Parfait, merci ! Est-ce que le Bellet sera encore au verre ?", 2, 9, 25],
    ["hugo", "Oui, il sera au verre. Je vous réserve aussi la planche de fromages si vous le souhaitez.", 2, 10, 2],
  ] };
  const chatLea = { a: "camille", b: "lea", creator: "lea", seenByLast: ["lea", "camille"], messages: [
    ["lea", `Tu es dispo jeudi ${+parisYmd(events[0].startAt).slice(8)} pour la dégustation à La Vigne Bleue ?`, 2, 12, 5],
    ["camille", "Oui, je me suis inscrite ce matin !", 2, 12, 20],
    ["lea", "Super, je m'inscris aussi. On se retrouve devant à 18 h 45 ?", 2, 12, 31],
    ["camille", "Parfait, à jeudi alors.", 2, 12, 40],
    ["lea", "J'ai hâte, il paraît que Hugo sort ses Bandol.", 1, 8, 15],
  ] };
  const chats = [chatHugo, chatLea].map((c) => ({ ...c, messages: c.messages.map(([sender, text, d, h, m], i) => ({ n: i + 1, sender, text, sendAt: at(d, h, m) })) }));

  // Notifications internes à montrer (celles que les déclencheurs ne produiront pas : posts, commentaires, likes sont en seed:true).
  const notifications = [
    { to: "camille", id: "like-demo-post-06-demo-lea", type: "like", actor: "lea", body: "a aimé votre publication.", route: "/post/demo-post-06", at: hoursAfter(postById["demo-post-06"].createdAt, 4), isRead: true },
    { to: "camille", id: "comment-demo-c-12", type: "comment", actor: "thomas", body: "a laissé un commentaire.", excerpt: "Un des meilleurs vins de la carte, très bon choix.", route: "/post/demo-post-06", at: sendAtById["demo-c-12"], isRead: true },
    { to: "camille", id: "comment-demo-c-18", type: "comment", actor: "lea", body: "a laissé un commentaire.", excerpt: "Chèvre et Sancerre, un grand classique.", route: "/post/demo-post-10", at: sendAtById["demo-c-18"], isRead: false },
    { to: "camille", id: "like-demo-post-10-demo-thomas", type: "like", actor: "thomas", body: "a aimé votre publication.", route: "/post/demo-post-10", at: hoursAfter(postById["demo-post-10"].createdAt, 9), isRead: false },
    ...["demo-post-10", "demo-post-09", "demo-post-08"].map((id) => ({ to: "hugo", id: `post-${id}`, type: "post", actor: postById[id].author, body: "a publié une dégustation chez vous.", route: `/post/${id}`, at: hoursAfter(postById[id].createdAt, 0.2), isRead: id !== "demo-post-10" })),
  ];

  // Blog : corps en HTML simple (p, br, b, strong : seules balises rendues par l'app). Publiés il y a 2, 6 et 11 jours.
  const A = (n, daysAgo, hour, category, title, excerpt, readingMinutes, paragraphs) =>
    ({ id: `demo-article-${n}`, title, category, excerpt, readingMinutes, body: paragraphs.map((t) => `<p>${t}</p>`).join(""), image: `article-${n}.jpg`,
      author: "Rédaction WineShare", publishedAt: at(daysAgo, hour) });
  const articles = [
    A(1, 2, 9, "Conseils", "Comment lire une étiquette de vin",
      "Appellation, millésime, degré, mise en bouteille : l'étiquette dit beaucoup de choses, encore faut-il savoir où regarder.", 3, [
        "Avant même de déboucher, la bouteille vous renseigne. Il suffit de repérer quelques mentions, toujours les mêmes.",
        "<strong>Le nom et l'appellation.</strong> Le nom désigne le domaine, le château ou la cuvée. L'appellation (AOP ou IGP) indique l'origine et le cadre de production : une appellation précise suppose un terroir délimité et des règles de culture et d'élaboration.",
        "<strong>Le millésime.</strong> C'est l'année de la récolte, pas celle de la mise en vente. Il compte parce que chaque saison a son climat, qui marque le style du vin.",
        "<strong>Le degré et le volume.</strong> Le degré d'alcool, exprimé en pourcentage, donne une idée de la puissance du vin. Le volume courant est de 75 cl.",
        "<strong>La mise en bouteille.</strong> « Mis en bouteille au domaine » ou « à la propriété » signifie que le vigneron a embouteillé lui-même. Le cépage figure souvent, mais il n'est pas toujours obligatoire.",
        "Enfin, la mention des sulfites et le pictogramme déconseillant l'alcool aux femmes enceintes sont imposés. Une étiquette claire n'est pas une garantie de qualité, mais c'est un bon point de départ pour choisir."]),
    A(2, 6, 10, "Conseils", "Réussir ses accords mets et vins",
      "Quelques repères simples pour que le plat et le verre se mettent mutuellement en valeur.", 3, [
        "Un bon accord n'a rien d'une science exacte : c'est affaire de goût, et quelques repères suffisent pour éviter les fausses notes.",
        "<strong>Chercher l'équilibre.</strong> Un plat délicat appelle un vin léger ; un plat riche ou puissant supporte un vin plus structuré. L'un ne doit pas écraser l'autre.",
        "<strong>Jouer sur l'harmonie ou le contraste.</strong> On peut rapprocher des saveurs proches, ou au contraire opposer : la fraîcheur d'un vin blanc sec relève par exemple très bien les huîtres ou un plat un peu gras.",
        "<strong>Regarder les tanins.</strong> Ces substances, présentes surtout dans les vins rouges, s'accordent volontiers avec une viande rouge, mais s'accommodent mal d'un plat très épicé ou d'un poisson délicat.",
        "<strong>Penser au local.</strong> Les mets et les vins d'une même région ont grandi ensemble : c'est souvent une valeur sûre.",
        "Pour le dessert, choisissez un vin au moins aussi sucré que lui, sans quoi il paraîtra aigre. Et surtout, goûtez : votre palais a le dernier mot."]),
    A(3, 11, 9, "Régions", "Les vins de Provence et de la région niçoise",
      "Du rosé de Provence au vignoble de Bellet, aux portes de Nice : un panorama du Sud-Est.", 4, [
        "La Provence est surtout connue pour ses rosés, qui y occupent une place centrale. Leur teinte pâle et leur fraîcheur séduisent bien au-delà de la région.",
        "Le climat joue un rôle essentiel : un fort ensoleillement, des étés secs et le mistral, qui assainit les vignes. Les cépages les plus courants sont le grenache, le cinsault, la syrah, le mourvèdre et, pour les blancs, le rolle.",
        "La région ne se limite pas au rosé. À Bandol, le mourvèdre donne des rouges de caractère, faits pour la garde. Cassis est réputée pour ses blancs.",
        "Aux portes de Nice, <strong>Bellet</strong> est un petit vignoble en appellation, planté sur les collines qui dominent la ville. On y trouve des cépages locaux rares, comme la folle noire et le braquet pour les rouges et les rosés, et le rolle pour les blancs.",
        "Ses volumes sont modestes : le meilleur moyen de les découvrir est d'aller chez les vignerons, ou chez les cavistes et bars à vins de la région.",
        "Que vous préfériez un rosé bien frais, un blanc aromatique ou un rouge de garde, le Sud-Est mérite qu'on s'y attarde, verre en main."]),
  ];

  // Statistiques de fiche : 60 jours (d-) + 24 mois (m-).
  const rand = rng(20261111);
  const days = Array.from({ length: 60 }, (_, i) => {
    const date = addDays(today, i - 59);
    const wd = dow(date), f = [0.7, 0.6, 0.8, 0.9, 1.0, 1.5, 1.7][wd]; // dim..sam
    const pv = Math.round(30 * (1 + i / 70) * f * (0.85 + 0.3 * rand()));
    return { date, profileViews: pv, clicks: Math.round(pv * (0.1 + 0.08 * rand())), eventViews: Math.round(pv * (0.2 + 0.15 * rand())),
      promoViews: Math.round(pv * (0.15 + 0.1 * rand())), likes: Math.floor(rand() * 4), comments: Math.floor(rand() * 3) };
  });
  const KEYS = ["profileViews", "clicks", "eventViews", "promoViews", "likes", "comments"];
  const stats = days.map((d) => ({ id: `d-${d.date}`, ...d }));
  const firstDay = days[0].date;
  const month0 = today.slice(0, 7);
  for (let k = 23; k >= 0; k--) {
    const [y, m] = month0.split("-").map(Number);
    const key = new Date(Date.UTC(y, m - 1 - k, 1)).toISOString().slice(0, 7);
    if (`${key}-01` >= firstDay) {
      const rows = days.filter((d) => d.date.startsWith(key));
      stats.push({ id: `m-${key}`, date: key, ...Object.fromEntries(KEYS.map((q) => [q, rows.reduce((s, r) => s + r[q], 0)])) });
    } else {
      const pv = Math.round(300 + (23 - k) * 38 * (0.9 + 0.2 * rand()));
      stats.push({ id: `m-${key}`, date: key, profileViews: pv, clicks: Math.round(pv * 0.14), eventViews: Math.round(pv * 0.3), promoViews: Math.round(pv * 0.22), likes: Math.round(pv * 0.04), comments: Math.round(pv * 0.015) });
    }
  }

  return { today, establishment, wines, events, promotions, posts, comments, likes, friendships, follows, reservations, chats, notifications, stats, articles, nameOf };
}
