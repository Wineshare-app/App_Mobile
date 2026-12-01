import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';

/// Liste blanche du pro (spec notifications pro, « Décisions »), plus étroite que celle du client : seule la
/// fiche d'établissement est suivie, et encore la sienne (cf. [resolveNotificationRoute]). Même forme
/// d'identifiant que le client. Les payloads de push ne sont pas fiables : toute autre valeur est ignorée.
final _establishment = RegExp(r'^/establishment/([A-Za-z0-9_-]+)$');

/// L'aperçu de la fiche (p-096, ouvert par l'œil de l'onglet Établissement) si [route] est `/establishment/{id}`
/// avec l'identifiant de la fiche du compte, [ownEstablishmentId] ; `null` sinon (autre route, fiche d'un autre,
/// fiche pas encore chargée, route mal formée). L'aperçu est une route racine plein écran : il s'ouvre depuis
/// n'importe où, sans passer par l'onglet.
PageRouteInfo? resolveNotificationRoute(String? route, {required String? ownEstablishmentId}) {
  final id = route == null ? null : _establishment.firstMatch(route)?.group(1);
  return id != null && id == ownEstablishmentId ? const EstablishmentPreviewRoute() : null;
}

/// Ouvre la destination de [route] sur le routeur racine ; sans effet hors liste blanche, si la fiche est
/// illisible ou si [context] n'est plus monté. Attend la fiche (`myEstablishmentProvider`) si elle n'est pas
/// encore chargée : au démarrage à froid depuis un push, personne ne l'a lue avant.
Future<void> openNotificationRoute(BuildContext context, String? route) async {
  if (!context.mounted || route == null || !_establishment.hasMatch(route)) return;
  final container = ProviderScope.containerOf(context, listen: false);
  // La fiche est `autoDispose` : cet abonnement la garde en vie pendant l'attente.
  final keepAlive = container.listen(myEstablishmentProvider, (_, _) {});
  String? ownId;
  try {
    ownId = (await container.read(myEstablishmentProvider.future))?.id;
  } catch (e) {
    debugPrint('notifications : fiche illisible, route ignorée ($e)');
    return;
  } finally {
    keepAlive.close();
  }
  final target = resolveNotificationRoute(route, ownEstablishmentId: ownId);
  if (target != null && context.mounted) context.router.root.push(target);
}

/// Chemin demandé par un push : `data['metadata']` est un JSON texte (FCM n'accepte que des chaînes) portant
/// `route` ; `null` si absent ou illisible.
String? pushRoutePath(Map<String, dynamic> data) {
  Object? metadata = data['metadata'];
  if (metadata is String) {
    try {
      metadata = jsonDecode(metadata);
    } on FormatException {
      return null;
    }
  }
  final route = metadata is Map ? metadata['route'] : null;
  return route is String ? route : null;
}

/// Ouvre la destination d'un push (app en arrière-plan ou fermée).
Future<void> openPushRoute(BuildContext context, Map<String, dynamic> data) => openNotificationRoute(context, pushRoutePath(data));

/// Tap sur la notification locale affichée au premier plan : le payload est le `data` du push en JSON texte
/// (core : `jsonEncode(message.data)`). Illisible ou pas un objet : ignoré.
Future<void> openPushPayload(BuildContext context, String? payload) async {
  if (payload == null || payload.isEmpty) return;
  Object? data;
  try {
    data = jsonDecode(payload);
  } on FormatException {
    return;
  }
  if (data is Map<String, dynamic>) await openPushRoute(context, data);
}
