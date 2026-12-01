import 'dart:async';

import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

import 'package:kosmos_chat/backend/controller/status_controller.dart';
import 'package:kosmos_chat/backend/model/tchat_status/tchat_status_model.dart';

final statusProvider = ChangeNotifierProvider<StatusProvider>((ref) {
  return StatusProvider();
});

/// Riverpod ChangeNotifier that listens to the `tchat/status` node in
/// Firebase Realtime Database and exposes the current presence status
/// of all users across all tchats.
///
/// Initialized via [init] when the chat list page loads. The stream
/// remains active for the lifetime of the provider.
class StatusProvider with ChangeNotifier {
  List<TchatStatusModel> _statusList = [];
  List<TchatStatusModel> get statusList => _statusList;

  StreamSubscription? _statusSubscription;

  /// Starts (or restarts) the Firebase Realtime Database stream listener
  /// on the `tchat/status` node. Parses incoming snapshots into
  /// [TchatStatusModel] objects and notifies listeners on each update.
  ///
  /// The callback is intentionally synchronous to avoid race conditions
  /// between consecutive onValue events.
  void init() async {
    if (_statusSubscription != null) {
      await _statusSubscription!.cancel();
    }
    _statusList = [];

    _statusSubscription =
        FirebaseDatabase.instance.ref("tchat/status").onValue.listen(
      (event) {
        try {
          // If the snapshot is null/empty, clear the list and notify
          if (event.snapshot.value == null) {
            _statusList = [];
            notifyListeners();
            return;
          }

          final Map<String, dynamic> data = Map<String, dynamic>.from(
              event.snapshot.value as Map<dynamic, dynamic>);

          // Build a new list atomically to avoid partial state
          final List<TchatStatusModel> newStatusList = [];

          for (final tchatId in data.keys) {
            final tchatData = data[tchatId];
            if (tchatData == null) continue;

            final Map<String, dynamic> usersMap;
            try {
              usersMap =
                  Map<String, dynamic>.from(tchatData as Map<dynamic, dynamic>);
            } catch (_) {
              continue;
            }

            // Parse each user's status entry within this tchat
            final List<TchatUserStatusModel> userStatuses = [];
            for (final userId in usersMap.keys) {
              final userData = usersMap[userId];
              if (userData == null) continue;

              final Map<String, dynamic> statusMap;
              try {
                statusMap = Map<String, dynamic>.from(
                    userData as Map<dynamic, dynamic>);
              } catch (_) {
                continue;
              }

              if (statusMap["status"] == null) continue;

              final parsedStatus =
                  stringToEnum(TchatingStatus.values, statusMap["status"]);
              if (parsedStatus == null) continue;

              userStatuses.add(TchatUserStatusModel(
                userId: userId,
                status: parsedStatus,
                lastUpdate: statusMap["lastUpdate"] != null
                    ? DateTime.fromMillisecondsSinceEpoch(
                        statusMap["lastUpdate"] as int)
                    : null,
              ));
            }

            newStatusList.add(TchatStatusModel(
              tchatId: tchatId,
              status: userStatuses,
            ));
          }

          // Replace the list atomically and notify
          _statusList = newStatusList;
          notifyListeners();
        } catch (e) {
          printExcept(e);
        }
      },
      onError: (error) {
        printExcept(error);
      },
    );
  }

  /// Returns the most relevant status for a given tchat, excluding the
  /// current user.
  ///
  /// Priority order: typing/audioRec > multipleOnline (groups) > online > offline.
  ///
  /// For group chats with multiple online users (and no one typing/recording),
  /// returns a synthetic [TchatUserStatusModel] with [TchatingStatus.multipleOnline]
  /// where [userId] contains the count of online users as a string.
  TchatUserStatusModel? getTchatingStatus(String tchatId,
      [bool isGroup = false]) {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) return null;

    final TchatStatusModel? tchatStatus =
        _statusList.firstWhereOrNull((element) => element.tchatId == tchatId);
    final Iterable<TchatUserStatusModel>? userStatus = tchatStatus?.status
        .where((element) => element.userId != currentUser.uid);

    // Check for active statuses first (typing, audioRec)
    final TchatUserStatusModel? activeStatus = userStatus?.firstWhereOrNull(
        (element) =>
            element.status != TchatingStatus.offline &&
            element.status != TchatingStatus.online);
    if (activeStatus != null) {
      return activeStatus;
    }

    // For groups: return multipleOnline if more than one user is online
    if (isGroup) {
      final onlineCount = userStatus
              ?.where((element) => element.status == TchatingStatus.online)
              .length ??
          0;
      if (onlineCount > 1) {
        return TchatUserStatusModel(
          userId: onlineCount.toString(),
          status: TchatingStatus.multipleOnline,
        );
      }
    }

    return (userStatus?.isEmpty ?? true) ? null : userStatus!.first;
  }

  @override
  void dispose() {
    _statusSubscription?.cancel();
    _statusSubscription = null;
    super.dispose();
  }
}
