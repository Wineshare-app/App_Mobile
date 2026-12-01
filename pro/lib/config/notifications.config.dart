import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:skeleton/skeleton.dart';
import 'package:wineshare_pro/util/notification_route.dart';

EventConfiguration initNotificationPush() {
  return EventConfiguration(
    enablePushNotificationConfig: true,
    // Tap sur un push, app en arrière-plan (`onMessageOpenedApp`) ou fermée (`getInitialMessage`, appelé par le
    // skeleton une fois le routeur prêt) : le core passe par ce même hook.
    onMessageBackground: (BuildContext context, WidgetRef? ref, RemoteMessage message) => openPushRoute(context, message.data),
    onMessage: (BuildContext context, WidgetRef? ref, RemoteMessage message) {
      if (Platform.isAndroid) {
        String type = message.data["type"] ?? "default";
        Map<String, dynamic> metadata = jsonDecode(
          message.data["metadata"] ?? "{}",
        );
        printDebug("EventConfiguration::onMessage->type = $type");
        printDebug(
          "EventConfiguration::onMessage->metadata = ${metadata.toString()}",
        );
      }
    },
    // Tap sur la notification locale affichée au premier plan.
    onSelectNotification: (BuildContext context, WidgetRef? ref, NotificationResponse payload) => openPushPayload(context, payload.payload),
  );
}
