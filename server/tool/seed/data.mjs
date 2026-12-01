// Données de la maquette (pages 40-56, 58-63) pour le seed Firestore.
const img = (seed, w = 800, h = 600) => `https://picsum.photos/seed/${seed}/${w}/${h}`;
// Horaires (minutes depuis minuit, `close` peut dépasser 1440) — clés de `kOpeningHoursDays` (pro, opening_hours.dart).
const week = (days, open, close) => Object.fromEntries(["mon", "tue", "wed", "thu", "fri", "sat", "sun"].map((d) => [d, days.includes(d) ? { closed: false, open, close } : { closed: true }]));

export const establishments = [
  { id: "le-barav", name: "Le Barav", type: "bar", city: "Paris 3e", postalCode: "75003", region: "Île-de-France", department: "Paris", country: "France", address: "6 rue Charles-François Dupuis, Paris 3e", location: { lat: 48.8656, lng: 2.3644 },
    tags: ["Tranquille", "Petite restauration", "Terrasse", "Vins nature"], description: "Bar à vin chaleureux au cœur du Marais, sélection pointue de vins nature et petite cuisine de saison.",
    partner: true, openUntil: "22h", images: [img("le-barav")], contactEmail: "contact@exemple.fr", contactPhone: "+33100000000", visible: true },
  { id: "la-cave-d-or", name: "La Cave d'Or", type: "caviste", city: "Paris 11e", postalCode: "75011", region: "Île-de-France", department: "Paris", country: "France", address: "12 rue Oberkampf, Paris 11e", location: { lat: 48.8649, lng: 2.3703 },
    tags: ["Dégustation"], description: "Caviste indépendant, dégustations tous les jeudis.", partner: false, openUntil: "20h", images: [img("la-cave-d-or")],
    visible: true, openingHours: week(["mon", "tue", "wed", "thu", "fri", "sat"], 600, 1200) },
  { id: "vins-and-co", name: "Vins & Co", type: "bar", city: "Paris 10e", postalCode: "75010", region: "Île-de-France", department: "Paris", country: "France", address: "5 rue des Vinaigriers, Paris 10e", location: { lat: 48.8734, lng: 2.3620 },
    tags: ["Terrasse"], description: "Bar à vin de quartier avec grande terrasse.", partner: false, openUntil: "23h", images: [img("vins-and-co")],
    visible: true, openingHours: week(["tue", "wed", "thu", "fri", "sat"], 1020, 1500) },
];

export const wines = [
  { id: "chateau-margaux-2018", name: "Château Margaux Millésime 2018", region: "Bordeaux, France", appellation: "Margaux AOC", country: "FR", color: "rouge", bottlePrice: 12, glassPrice: null, image: img("margaux", 400, 400), establishmentIds: ["le-barav", "la-cave-d-or", "vins-and-co"] },
  { id: "saint-emilion-grand-cru-2020", name: "Saint-Émilion Grand Cru 2020", region: "Bordeaux, France", appellation: "Cabernet franc", country: "FR", color: "rouge", bottlePrice: null, glassPrice: 11, image: img("saint-emilion", 400, 400), establishmentIds: ["la-cave-d-or"] },
];

export const events = [
  { id: "soiree-degustation-bordeaux", title: "Soirée dégustation Bordeaux", category: "soiree", establishmentId: "le-barav", establishmentName: "Le Barav", city: "Paris 3e", address: "6 rue Dupuis, Paris 3e",
    startAt: new Date("2026-06-14T19:00:00+02:00"), endAt: new Date("2026-06-14T22:00:00+02:00"), capacity: 30, registeredCount: 22, partner: true, vipCost: 50, free: false,
    description: "Une soirée d'exception autour des grands crus de Bordeaux, animée par notre sommelier. Dégustation de 6 vins + planche de fromages affinés.", image: img("soiree-bordeaux") },
  { id: "atelier-accords-mets-vins", title: "Atelier accords mets & vins", category: "atelier", establishmentId: "la-cave-d-or", establishmentName: "La Cave d'Or", city: "Lyon", address: "120 Rue de St Cyr, Lyon",
    startAt: new Date("2026-06-20T18:30:00+02:00"), endAt: new Date("2026-06-20T20:00:00+02:00"), capacity: 30, registeredCount: 27, partner: false, vipCost: 0, free: true,
    description: "Apprenez à marier vins et plats avec notre sommelier.", image: img("atelier-accords") },
  { id: "salon-vignobles-bordelais", title: "Salon des vignobles bordelais", category: "salon", establishmentId: "le-barav", establishmentName: "Le Barav", city: "Paris 3e", address: "6 rue Dupuis, Paris 3e",
    startAt: new Date("2026-05-14T19:00:00+02:00"), endAt: new Date("2026-05-14T22:00:00+02:00"), capacity: 100, registeredCount: 100, partner: true, vipCost: 30, free: false,
    description: "Rencontrez 20 vignerons bordelais.", image: img("salon-bordeaux") },
];

export const promotions = [
  { id: "promo-30-vins-nature", title: "-30% sur les vins nature", badge: "-30%", establishmentId: "le-barav", establishmentName: "Le Barav", city: "Paris 3e", validUntil: new Date("2026-06-30T23:59:59+02:00"), validityLabel: "Valable jusqu'au 30 juin", description: "Profitez de -30% sur toute notre sélection de vins nature, du 1er au 30 juin. Offre valable en boutique sur présentation de l'application.", image: img("promo-nature") },
  { id: "promo-10e-vins-nature", title: "10 € sur les vins nature", badge: "-10€", establishmentId: "le-barav", establishmentName: "Le Barav", city: "Paris 3e", validUntil: new Date("2026-07-01T23:59:59+02:00"), validityLabel: "Valable jusqu'au 1er juillet", description: "10 € de réduction dès 25 € d'achat.", image: img("promo-10") },
  { id: "promo-2-plus-1", title: "2 bouteilles achetées = 1 offerte", badge: "2+1", establishmentId: "la-cave-d-or", establishmentName: "La Cave d'Or", city: "Lyon", validUntil: new Date("2026-06-15T23:59:59+02:00"), validityLabel: "Ce week-end uniquement", description: "Sur toute la cave, ce week-end.", image: img("promo-2-1") },
];

export const articles = [
  { id: "lire-une-etiquette", title: "Comment lire une étiquette de vin ?", category: "Conseils", excerpt: "Appellation, millésime, cépage… on décrypte tout ce qu'il faut savoir avant d'acheter.", readingMinutes: 5, publishedAt: new Date("2026-06-12T09:00:00+02:00"), author: "Rédaction WineShare", image: img("etiquette"),
    body: "<p>L'étiquette d'une bouteille est une véritable carte d'identité. On y retrouve l'appellation, le millésime, le domaine et souvent le cépage dominant.</p><p>Commencez par repérer l'<b>appellation (AOC)</b> : elle garantit l'origine géographique et un cahier des charges précis. Le <b>millésime</b> indique l'année de récolte.</p><p>Le <b>domaine</b> ou le château désigne le producteur. La mention « mis en bouteille à la propriété » signale un vin élaboré et embouteillé sur place, gage de suivi du raisin jusqu'au flacon. Enfin, le <b>degré d'alcool</b> et la contenance sont obligatoires : un vin à 12 % sera plus léger qu'un vin à 14,5 %.</p>" },
  { id: "5-vignobles-ete", title: "Les 5 vignobles à visiter cet été", category: "Régions", excerpt: "De la Bourgogne à la Loire, notre sélection des plus belles routes des vins.", readingMinutes: 7, publishedAt: new Date("2026-06-08T09:00:00+02:00"), author: "Rédaction WineShare", image: img("vignobles"),
    body: "<p>L'été est la saison idéale pour parcourir les routes des vins françaises. De la Bourgogne à la Loire en passant par l'Alsace, chaque région offre un patrimoine viticole et des paysages uniques à découvrir.</p><p>Visitez les domaines familiaux, participez à des dégustations en cave et profitez des marchés locaux pour compléter votre escapade œnologique.</p>" },
  { id: "accords-mets-vins", title: "Réussir ses accords mets et vins", category: "Conseils", excerpt: "Les règles simples pour marier un plat et un vin sans se tromper.", readingMinutes: 4, publishedAt: new Date("2026-06-02T09:00:00+02:00"), author: "Rédaction WineShare", image: img("accords"),
    body: "<p>Un bon accord repose sur l'équilibre : ni le plat ni le vin ne doivent dominer. Un plat riche appelle un vin qui a du <b>corps</b>, un plat délicat un vin plus léger.</p><p>Pensez aussi à l'<b>accord régional</b> : une choucroute avec un riesling d'Alsace, un cassoulet avec un vin du Sud-Ouest. Les produits d'une même terre se répondent souvent naturellement.</p><p>Enfin, jouez sur les contrastes : un fromage bleu salé s'accorde à merveille avec un vin <b>liquoreux</b> comme un sauternes.</p>" },
];

// ---- Feed Accueil (p.13-17). Auteurs = snapshots fictifs, AUCUN doc users (trigger onCreateUser → mail).
const avatar = (seed) => ({ url: img(`avatar-${seed}`, 200, 200), compressedUrl: img(`avatar-${seed}`, 100, 100) });
const anna = { id: "seed-anna", firstname: "Anna", lastname: "Clark", userProfileImage: avatar("anna"), badge: "sommelier" };
const david = { id: "seed-david", firstname: "David", lastname: "Lee", userProfileImage: avatar("david"), badge: null };
const margot = { id: "seed-margot", firstname: "Margot", lastname: "Dupont", userProfileImage: avatar("margot"), badge: null };
const barav = { id: "le-barav", name: "Le Barav", city: "Paris, France", lat: 48.8656, lng: 2.3644 };
const caveDor = { id: "la-cave-d-or", name: "La Cave d'Or", city: "Paris, France", lat: 48.8649, lng: 2.3703 };
const hoursAgo = (h) => new Date(Date.now() - h * 3600 * 1000);
const videos = {
  BigBuckBunny: { url: "https://test-videos.co.uk/vids/bigbuckbunny/mp4/h264/360/Big_Buck_Bunny_360_10s_1MB.mp4", thumbnailUrl: img("thumb-bbb", 750, 544) },
  ElephantsDream: { url: "https://download.blender.org/durian/trailer/sintel_trailer-480p.mp4", thumbnailUrl: img("thumb-sintel", 750, 544) },
};
const video = (name) => ({ type: "video", ...videos[name] });
const lorem = "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Phasellus rutrum pulvinar ultricies. Etiam nec tincidunt velit vitae, mollis ante. Sed do eiusmod tempor incididunt ut labore et dolore magna aliqua.";

export const posts = [
  { id: "p-anna-barav", authorId: anna.id, author: anna, establishmentId: barav.id, establishment: barav, wineId: "chateau-margaux-2018", wineName: "Château Margaux Millésime 2018",
    rating: 4, description: lorem, media: [{ type: "photo", url: img("post-barav-1", 750, 544) }], createdAt: hoursAgo(2), likeCount: 18, replyCount: 4, shareCount: 1, status: "published" },
  { id: "p-anna-video", authorId: anna.id, author: anna, establishmentId: barav.id, establishment: barav, wineId: null, wineName: null,
    rating: 5, description: "Soirée dégustation au Barav, ambiance parfaite.", media: [video("BigBuckBunny")], createdAt: hoursAgo(5), likeCount: 7, replyCount: 0, shareCount: 0, status: "published" },
  { id: "p-david-cave", authorId: david.id, author: david, establishmentId: caveDor.id, establishment: caveDor, wineId: "saint-emilion-grand-cru-2020", wineName: "Saint-Émilion Grand Cru 2020",
    rating: 3, description: "Un Saint-Émilion charnu, tannins encore jeunes. À regoûter dans deux ans.", media: [{ type: "photo", url: img("post-cave-1", 750, 544) }], createdAt: hoursAgo(26), likeCount: 3, replyCount: 0, shareCount: 0, status: "published" },
  { id: "p-margot-barav", authorId: margot.id, author: margot, establishmentId: barav.id, establishment: barav, wineId: null, wineName: null,
    rating: 4, description: "", media: [{ type: "photo", url: img("post-barav-2", 750, 544) }], createdAt: hoursAgo(50), likeCount: 12, replyCount: 0, shareCount: 2, status: "published" },
  { id: "p-david-video", authorId: david.id, author: david, establishmentId: caveDor.id, establishment: caveDor, wineId: null, wineName: null,
    rating: 2, description: "Atelier accords mets & vins — la vidéo de la soirée.", media: [video("ElephantsDream")], createdAt: hoursAgo(80), likeCount: 1, replyCount: 0, shareCount: 0, status: "published" },
  { id: "p-margot-cave", authorId: margot.id, author: margot, establishmentId: caveDor.id, establishment: caveDor, wineId: "chateau-margaux-2018", wineName: "Château Margaux Millésime 2018",
    rating: 5, description: "Coup de cœur absolu.", media: [{ type: "photo", url: img("post-cave-2", 750, 544) }], createdAt: hoursAgo(200), likeCount: 25, replyCount: 0, shareCount: 4, status: "published" },
];

// 20 posts anciens générés pour exercer la pagination (page = 20) sur device.
const authors = [anna, david, margot];
const places = [barav, caveDor];
for (let i = 0; i < 20; i++) {
  const a = authors[i % authors.length];
  const p = places[i % places.length];
  posts.push({
    id: `p-seed-${String(i + 1).padStart(2, "0")}`, authorId: a.id, author: a, establishmentId: p.id, establishment: p,
    wineId: null, wineName: null, rating: (i % 5) + 1, description: `Dégustation n°${i + 1} chez ${p.name}. ${lorem}`,
    media: [{ type: "photo", url: img(`post-seed-${i + 1}`, 750, 544) }],
    createdAt: hoursAgo(240 + i * 12), likeCount: i % 7, replyCount: 0, shareCount: i % 3, status: "published",
  });
}

// posts/p-anna-barav/commentary — layout kosmos_commentary. `senderRef` ajouté par le seed.
export const comments = [
  { id: "c1", postId: "p-anna-barav", sender: david, commentary: "Lorem ipsum dolor sit amet, consectetur adipiscing elit. Fusce in dignissim risus.", note: 3, sendAt: hoursAgo(1.5), likedBy: [], likeCount: 0, metadata: null },
  { id: "c2", postId: "p-anna-barav", sender: margot, commentary: "Le Barav ne déçoit jamais !", note: 4, sendAt: hoursAgo(1.2), likedBy: [], likeCount: 0, metadata: null },
  { id: "c3", postId: "p-anna-barav", sender: anna, commentary: "Merci, on y retourne bientôt.", note: null, sendAt: hoursAgo(1), likedBy: [], likeCount: 0, metadata: { replyTo: { commentId: "c2", name: "Margot Dupont" } } },
  { id: "c4", postId: "p-anna-barav", sender: david, commentary: "Quel millésime ?", note: 4, sendAt: hoursAgo(0.5), likedBy: [], likeCount: 0, metadata: null },
];

// ---- Profils publics (p.4-9). Trigger onCreateUser (Firestore users/{id}) : mail vers *.invalid (inoffensif).
// `badgeXp` est calculé par le trigger onWriteUserBadges ; `wineCount`, `establishmentCount` et `friendCount` par seed.mjs
// (posts et `friendships` = sources de vérité) — jamais de valeur de maquette sans donnée derrière (spec profil v2 §6).
const seedUser = (a, { pseudo, city, bio, postCount, followerCount, followingCount }) => ({
  id: a.id, email: `${a.id}@wineshare.invalid`, firstname: a.firstname, lastname: a.lastname, pseudo, userProfileImage: a.userProfileImage,
  userType: "client", createdAt: hoursAgo(24 * 90),
  userData: { city, bio, postCount, followerCount, followingCount, vipPoints: 0, badges: [] },
});
// Mon réseau (spec réseau §7.1) : utilisateurs sans publication.
const person = (id, firstname, lastname) => ({ id, firstname, lastname, userProfileImage: avatar(id.replace("seed-", "")) });
const marc = person("seed-marc", "Marc", "Dubois");
const julie = person("seed-julie", "Julie", "Petit");
const thomas = person("seed-thomas", "Thomas", "Roy");
const lea = person("seed-lea", "Léa", "Martin");
const lucas = person("seed-lucas", "Lucas", "Martin");
const networkUser = (a, pseudo) => seedUser(a, { pseudo, city: "Paris, France", bio: "", postCount: 0, followerCount: 0, followingCount: 0 });
export const users = [
  seedUser(anna, { pseudo: "anna_clark", city: "Paris, France", bio: "🍷 Passionnée de vins naturels et amatrice de food. Phasellus rutrum pulvinar ultricies.\n\nEtiam nec tincidunt velit vitae, mollis ante.",
    postCount: 9, followerCount: 1324, followingCount: 2 }),
  seedUser(david, { pseudo: "david_lee", city: "Lyon, France", bio: "Amateur de Côtes-du-Rhône.", postCount: 9, followerCount: 1, followingCount: 1 }),
  seedUser(margot, { pseudo: "margot_d", city: "Bordeaux, France", bio: "", postCount: 8, followerCount: 1, followingCount: 1 }),
  networkUser(marc, "marc_d"), networkUser(julie, "julie.p"), networkUser(thomas, "thomasroy"), networkUser(lea, "lea.m"), networkUser(lucas, "lucas.m"),
];
// Arêtes follow croisées : anna → david, anna → margot, david → anna, margot → anna (followerCount ci-dessus = valeur maquette, pas le nombre d'arêtes).
export const follows = [["seed-anna", "seed-david"], ["seed-anna", "seed-margot"], ["seed-david", "seed-anna"], ["seed-margot", "seed-anna"]];
// Amitiés entre utilisateurs seed (spec réseau §2.1) : id = uids triés joints par « _ ». Les relations avec le compte de
// test (uid propre au projet) ne sont pas ici : elles relèvent de la recette.
const daysAgo = (d) => new Date(Date.now() - d * 24 * 3600 * 1000);
export const friendships = [
  { from: "seed-marc", to: "seed-julie", status: "accepted", sentAt: daysAgo(20), acceptedAt: daysAgo(20) },
  { from: "seed-marc", to: "seed-lea", status: "accepted", sentAt: daysAgo(15), acceptedAt: daysAgo(15) },
];
