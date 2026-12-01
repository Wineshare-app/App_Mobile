import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import '../theme/ws_color.dart';
import '../theme/ws_text.dart';

/// `true` quand aucun réseau. Émet l'état courant puis chaque changement.
Stream<bool> connectivityOfflineStream() async* {
  final c = Connectivity();
  yield (await c.checkConnectivity()).contains(ConnectivityResult.none);
  yield* c.onConnectivityChanged.map((list) => list.contains(ConnectivityResult.none));
}

/// Bandeau rouge « Pas de connexion Internet » (p.37) posé au-dessus du contenu du shell.
/// Possède son abonnement à la connectivité ; [isOffline] permet d'injecter un stream (tests).
/// [onBackOnline] est appelé une fois, quand le réseau revient après une coupure vue par le bandeau (jamais au démarrage).
class WsOfflineBanner extends StatefulWidget {
  final Stream<bool>? isOffline;
  final String offlineLabel;
  final VoidCallback? onBackOnline;
  final Widget child;
  const WsOfflineBanner({super.key, this.isOffline, required this.offlineLabel, this.onBackOnline, required this.child});

  @override
  State<WsOfflineBanner> createState() => _WsOfflineBannerState();
}

class _WsOfflineBannerState extends State<WsOfflineBanner> {
  late final StreamSubscription<bool> _sub;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _sub = (widget.isOffline ?? connectivityOfflineStream()).listen((v) {
      if (v == _offline) return;
      final back = _offline && !v;
      setState(() => _offline = v);
      if (back) widget.onBackOnline?.call();
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        if (_offline)
          Material(
            color: WsColor.danger,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: formatHeight(32),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Iconsax.wifi, color: WsColor.white, size: formatWidth(14)),
                  sw(8),
                  Text(widget.offlineLabel, style: WsText.medium(12, color: WsColor.white)),
                ]),
              ),
            ),
          ),
        // Le bandeau consomme déjà la status bar : on retire le padding haut du contenu (sans changer
        // la forme de l'arbre, pour ne pas remonter le child à chaque bascule).
        Expanded(child: MediaQuery.removePadding(context: context, removeTop: _offline, child: widget.child)),
      ]);
}
