import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// Nombre de vins et d'avis montrés en aperçu sur la fiche (Figma : « 3 / 27 », 2 cartes d'avis).
const int kEstablishmentWinePreview = 3;
const int kEstablishmentReviewPreview = 2;

/// Plafond d'affichage de la carte des vins (spec carte des vins pro §1.2) : les 5 premiers vins dans
/// l'ordre choisi par le pro, partenaires compris ; un établissement Premium n'est pas plafonné. Même
/// valeur que `kFreeWineDisplay` de WineShare-pro/lib/util/quota.dart.
const int kFreeWineDisplay = 5;

/// Carte des vins écrite par l'app pro : establishments/{id}/wineList, triée par `rank`. Convertie en
/// `WineModel` pour que `WsWineRow` et la fiche restent inchangés.
class WineListReader {
  final FirebaseFirestore _db;
  WineListReader([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;

  Future<List<WineModel>> forEstablishment(String id, {required bool premium}) async {
    final ordered = _db.collection(FsCollections.establishments).doc(id).collection('wineList').orderBy('rank');
    final snap = await (premium ? ordered : ordered.limit(kFreeWineDisplay)).get();
    return [
      for (final d in snap.docs)
        if (_wineOf(d.id, d.data(), id) case final w?) w,
    ];
  }

  static WineModel? _wineOf(String entryId, Map<String, dynamic> d, String establishmentId) {
    String str(Object? v) => v is String ? v : '';
    double? price(Object? v) => v is num && v > 0 ? v.toDouble() : null;
    final name = str(d['name']);
    if (name.isEmpty) return null;
    return WineModel(
      id: str(d['wineId']).isEmpty ? entryId : str(d['wineId']),
      name: name,
      region: str(d['region']),
      appellation: str(d['appellation']),
      country: str(d['country']),
      glassPrice: price(d['glassPrice']),
      bottlePrice: price(d['bottlePrice']),
      image: str(d['image']).isEmpty ? null : str(d['image']),
      establishmentIds: [establishmentId],
    );
  }
}

final wineListReaderProvider = Provider((_) => WineListReader());

/// Dernière position connue, sans jamais demander la permission ni attendre un fix.
/// La fiche ne doit pas déclencher de popup système ni bloquer 8 s à l'ouverture (≠ `locateOnce`
/// de la publication, qui a besoin d'une position fraîche) : pas de position → pas de distance.
Future<(double, double)?> lastKnownPosition() async {
  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
    final p = await Geolocator.getLastKnownPosition();
    return p == null ? null : (p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}

/// Injectée pour les tests (même convention que `Locate` de la publication) : sans override,
/// la vraie dernière position connue.
final lastKnownPositionProvider = Provider<Future<(double, double)?> Function()>((_) => lastKnownPosition);

/// Fiche établissement complète. Les blocs secondaires sont indépendants : l'échec de l'un
/// (index Firestore absent, droits, réseau) vide sa section sans faire tomber la page.
@immutable
class EstablishmentDetail {
  final EstablishmentModel establishment;
  final List<WineModel> wines;
  final PromotionModel? promotion;
  final List<PostModel> reviews;
  final double? distanceMeters;
  const EstablishmentDetail({required this.establishment, required this.wines, this.promotion, required this.reviews, this.distanceMeters});
}

Future<T> _safe<T>(Future<T> Function() run, T fallback, String label) async {
  try {
    return await run();
  } catch (e) {
    debugPrint('fiche établissement — $label indisponible: $e');
    return fallback;
  }
}

/// `null` = l'établissement n'existe pas (ou est illisible) → état « fiche indisponible ».
final establishmentDetailProvider = FutureProvider.autoDispose.family<EstablishmentDetail?, String>((ref, id) async {
  final establishments = ref.watch(establishmentRepositoryProvider);
  final e = await establishments.fetchById(id);
  if (e == null) return null;

  // Lancées ensemble puis attendues une à une : les trois requêtes sont indépendantes.
  final wines = _safe(() => ref.watch(wineListReaderProvider).forEstablishment(id, premium: e.premium), const <WineModel>[], 'carte des vins');
  final promotion = _safe<PromotionModel?>(() => establishments.promotionFor(id), null, 'offre');
  final reviews = _safe(() => ref.watch(postRepositoryProvider).fetchByEstablishment(id, limit: kEstablishmentReviewPreview), const <PostModel>[], 'avis');
  final position = ref.watch(lastKnownPositionProvider)();

  final pos = await position;
  return EstablishmentDetail(
    establishment: e,
    wines: await wines,
    promotion: await promotion,
    reviews: await reviews,
    distanceMeters: pos == null || e.lat == null || e.lng == null ? null : distanceMeters(pos.$1, pos.$2, e.lat!, e.lng!),
  );
});

/// Position (lat, lng) et abonnement Premium d'un établissement, pour la carte d'un évènement : ne lit que la fiche.
/// `null` = pas d'identifiant, fiche absente ou sans coordonnées ; une erreur de lecture se traite à l'appel avec `.valueOrNull` (`.value` lève l'erreur en riverpod 2.6).
final establishmentPositionProvider = FutureProvider.autoDispose.family<(double, double, bool)?, String>((ref, id) async {
  if (id.isEmpty) return null;
  final e = await ref.watch(establishmentRepositoryProvider).fetchById(id);
  return e?.lat == null || e?.lng == null ? null : (e!.lat!, e.lng!, e.premium);
});
