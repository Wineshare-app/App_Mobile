import 'dart:io' show Platform;

import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart' hide GoogleMapController;
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:wineshare/util/map_markers.dart';

/// Encart « S'y rendre » de la page d'un évènement : carte figée avec un repère sur [position],
/// ou, sans position, bloc tapable. Un appui, où qu'il tombe, appelle [onTap]. Le repère est celui
/// de l'Explorer : vert si l'établissement est [premium], gris sinon.
class EventMapCard extends HookWidget {
  final (double, double)? position;
  final bool premium;
  final VoidCallback onTap;
  const EventMapCard({super.key, this.position, this.premium = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pos = position;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final icon = useFuture(useMemoized(() => ExplorePins.of(premium: premium, selected: false, dpr: dpr), [premium, dpr])).data;
    final radius = BorderRadius.circular(r(WsDimens.formRadius));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: formatHeight(WsDimens.eventMapHeight),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: WsColor.surfaceMuted,
          borderRadius: radius,
          border: Border.all(color: WsColor.evCardBorder),
        ),
        child: pos == null
            ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(WsGlyphs.location, size: formatWidth(28), color: WsColor.primaryFeed),
                sh(WsDimens.estBlockGap),
                Text('app.feed.go'.tr(), style: WsText.eventReadMore),
              ])
            : IgnorePointer(
                child: GoogleMap(
                  initialCameraPosition: CameraPosition(target: LatLng(pos.$1, pos.$2), zoom: 15),
                  markers: {
                    Marker(
                      markerId: const MarkerId('event'),
                      position: LatLng(pos.$1, pos.$2),
                      anchor: const Offset(.5, 1),
                      // Repli avant le chargement de l'icône : comme sur l'Explorer.
                      icon: icon ?? BitmapDescriptor.defaultMarkerWithHue(premium ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueAzure),
                    ),
                  },
                  scrollGesturesEnabled: false,
                  zoomGesturesEnabled: false,
                  rotateGesturesEnabled: false,
                  tiltGesturesEnabled: false,
                  zoomControlsEnabled: false,
                  myLocationButtonEnabled: false,
                  mapToolbarEnabled: false,
                  liteModeEnabled: Platform.isAndroid, // iOS ne gère pas le mode lite
                ),
              ),
      ),
    );
  }
}
