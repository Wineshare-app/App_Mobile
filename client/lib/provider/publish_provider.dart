import 'package:geolocator/geolocator.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare/controller/publish_controller.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// Position courante ; null si permission refusée, service coupé ou timeout 8 s (spec §5).
Future<(double, double)?> locateOnce() async {
  try {
    var perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) return null;
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    final p = await Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 8)));
    return (p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}

/// Un brouillon par ouverture du flux (autoDispose : détruit quand plus aucune page publish n'est montée).
final publishControllerProvider = StateNotifierProvider.autoDispose<PublishController, PublishState>((ref) => PublishController(
      posts: ref.watch(postRepositoryProvider),
      storage: ref.watch(mediaStorageProvider),
      establishments: ref.watch(establishmentRepositoryProvider),
      wines: ref.watch(wineRepositoryProvider),
      locate: locateOnce,
    ));
