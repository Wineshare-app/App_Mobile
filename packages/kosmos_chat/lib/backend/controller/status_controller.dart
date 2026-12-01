import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

/// Represents the different presence states a user can have in a chat.
///
/// These statuses are written to Firebase Realtime Database and observed
/// in real-time by other participants in the conversation.
enum TchatingStatus {
  /// The user is not on the chat page or the app is in background.
  offline,

  /// The user is currently viewing the chat page.
  online,

  /// Multiple users are online in a group chat.
  multipleOnline,

  /// The user is actively typing a message.
  typing,

  /// The user is recording a voice message.
  audioRec;

  /// Returns the i18n key for displaying this status in the chat list preview.
  ///
  /// Only returns a value for active statuses (typing, audioRec) that should
  /// be shown as a subtitle in the chat list. Returns null for passive statuses
  /// (offline, online, multipleOnline) which are not displayed in the list.
  String? getStatusEvent() {
    switch (this) {
      case TchatingStatus.offline:
        return null;
      case TchatingStatus.online:
        return null;
      case TchatingStatus.typing:
        return "package.tchat.status.typing";
      case TchatingStatus.audioRec:
        return "package.tchat.status.audioRec";
      case TchatingStatus.multipleOnline:
        return null;
    }
  }

  /// Returns the i18n key for displaying this status in the message view header.
  ///
  /// Unlike [getStatusEvent], this includes the online and multipleOnline
  /// statuses since the message view header shows full presence information.
  /// Returns null only for offline (which uses [chatStatus] instead).
  String? getStatusTchatEvent() {
    switch (this) {
      case TchatingStatus.typing:
        return "package.tchat.status.typing";
      case TchatingStatus.audioRec:
        return "package.tchat.status.audioRec";
      case TchatingStatus.online:
        return "package.tchat.status.online";
      case TchatingStatus.offline:
        return null;
      case TchatingStatus.multipleOnline:
        return "package.tchat.status.multiple-online";
    }
  }
}

/// Formats a "last seen" timestamp into a human-readable localized string.
///
/// Returns different formats depending on when the user was last online:
/// - Today: "Online today at HH:mm"
/// - Yesterday: "Online yesterday at HH:mm"
/// - Older: "Online on dd/MM/yyyy"
String chatStatus(DateTime date) {
  DateTime now = DateTime.now();
  DateTime today = DateTime(now.year, now.month, now.day);
  DateTime yesterday = today.subtract(const Duration(days: 1));
  DateTime inputDate = DateTime(date.year, date.month, date.day);

  var timeFormatter = DateFormat('HH:mm');

  if (inputDate == today) {
    return "package.tchat.online-today-at".tr(args: [
      timeFormatter.format(date),
    ]);
  } else if (inputDate == yesterday) {
    return "package.tchat.online-yesterday-at".tr(args: [
      timeFormatter.format(date),
    ]);
  } else {
    return "package.tchat.online-at".tr(args: [
      "date.locale-format".tr(namedArgs: {
        "day": date.day.toString().padLeft(2, "0"),
        "month": date.month.toString().padLeft(2, "0"),
        "year": date.year.toString(),
      })
    ]);
  }
}

/// Handles writing user presence status to Firebase Realtime Database.
///
/// Status is stored at `tchat/status/{tchatId}/{userId}` and includes
/// both the status enum value and a UTC timestamp.
abstract class StatusController {
  /// Writes the current user's status to Firebase Realtime Database.
  ///
  /// Called from the message view (page enter/leave, app lifecycle changes)
  /// and the bottom message bar (typing detection, audio recording).
  ///
  /// Errors are caught and logged silently to avoid disrupting the UI.
  /// Returns early if the user is not authenticated.
  static Future<void> setStatus(String tchatId, TchatingStatus status) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await FirebaseDatabase.instance.ref("tchat/status/$tchatId").update({
        user.uid: {
          "status": enumToString(status),
          "lastUpdate": DateTime.now().toUtc().millisecondsSinceEpoch,
        },
      });
    } catch (e) {
      printExcept(e);
    }
  }
}
