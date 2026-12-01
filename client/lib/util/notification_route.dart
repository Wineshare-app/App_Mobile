import 'dart:convert';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:wineshare/routes/app_router.gr.dart';

/// Liste blanche des destinations d'une notification (spec notifications internes, « Routes »). Les payloads de
/// push ne sont pas fiables : toute autre valeur est ignorée.
final _allowed = RegExp(r'^/(post|user|event|establishment)/[A-Za-z0-9_-]+$');

/// Route typée de [route], `null` hors liste blanche. [type] (`comment`, `reply`) ouvre la publication sur sa
/// feuille de commentaires.
PageRouteInfo? resolveNotificationRoute(String? route, {String? type}) {
  if (route == null || !_allowed.hasMatch(route)) return null;
  final [_, kind, id] = route.split('/');
  return switch (kind) {
    'post' => PostRoute(id: id, openComments: type == 'comment' || type == 'reply'),
    'user' => UserProfileRoute(uid: id),
    'event' => EventRoute(id: id),
    _ => EstablishmentRoute(id: id),
  };
}

/// Destination d'un push : `data['metadata']` est un JSON texte (FCM n'accepte que des chaînes) portant `route`.
PageRouteInfo? resolvePushRoute(Map<String, dynamic> data) {
  Object? metadata = data['metadata'];
  if (metadata is String) {
    try {
      metadata = jsonDecode(metadata);
    } on FormatException {
      return null;
    }
  }
  if (metadata is! Map) return null;
  final route = metadata['route'], type = data['type'];
  return route is String ? resolveNotificationRoute(route, type: type is String ? type : null) : null;
}

/// Ouvre la destination d'un push ; sans effet hors liste blanche ou si [context] n'est plus monté.
void openPushRoute(BuildContext context, Map<String, dynamic> data) {
  final route = resolvePushRoute(data);
  if (route != null && context.mounted) context.router.root.push(route);
}

/// Tap sur la notification locale affichée au premier plan : le payload est le `data` du push en JSON texte
/// (core : `jsonEncode(message.data)`). Illisible ou pas un objet : ignoré.
void openPushPayload(BuildContext context, String? payload) {
  if (payload == null || payload.isEmpty) return;
  Object? data;
  try {
    data = jsonDecode(payload);
  } on FormatException {
    return;
  }
  if (data is Map<String, dynamic>) openPushRoute(context, data);
}
