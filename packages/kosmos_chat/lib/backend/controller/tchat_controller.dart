import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';
import 'package:kosmos_chat/backend/controller/cache/hive_controller.dart';
import 'package:kosmos_chat/backend/controller/interface/tchat_interface.dart';
import 'package:kosmos_chat/backend/controller/isolate/firebase_storage.dart';
import 'package:kosmos_chat/backend/model/enum.dart';
import 'package:kosmos_chat/backend/model/message/message_model.dart';
import 'package:kosmos_chat/backend/model/tchat/tchat_model.dart';
import 'package:kosmos_chat/backend/provider/message_list.dart';
import 'package:kosmos_chat/backend/utils/utils.dart';
import 'package:kosmos_chat/frontend/config/tchat_frontend_config.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:uuid/uuid.dart';
// ignore: depend_on_referenced_packages
import 'package:dartz/dartz.dart' as dz;

/// TchatController - Main controller for chat functionality.
///
/// This controller implements [TchatInterface] and provides all the necessary
/// methods to manage chat conversations (tchats) using Firebase Firestore as
/// the backend database.
///
/// ## Key Features:
/// - Real-time chat list streaming with Firestore listeners
/// - Message streaming for individual conversations
/// - Chat creation (one-to-one and group chats)
/// - Media upload and caching management
/// - Mute/unmute functionality
/// - Read receipts and seen status tracking
///
/// ## Firebase Structure:
/// - Collection: "tchat" - stores all chat metadata
/// - Sub-collection: "tchat/{tchatId}/messages" - stores messages for each chat
/// - Collection: "users" - stores user data
class TchatController implements TchatInterface {
  const TchatController() : super();

  /// Updates the mute status of a chat for a specific user.
  ///
  /// When a user mutes a chat, their userId is added to the "chatMutedBy" array.
  /// When unmuted, their userId is removed from the array.
  ///
  /// Parameters:
  /// - [userId]: The ID of the user muting/unmuting the chat
  /// - [tchatId]: The ID of the chat to mute/unmute
  /// - [mute]: true to mute, false to unmute
  ///
  /// Throws an exception if the Firestore operation fails.
  @override
  Future<void> updateMute(String userId, String tchatId, bool mute) async {
    try {
      await FirebaseFirestore.instance.collection("tchat").doc(tchatId).update({
        "chatMutedBy": mute
            ? FieldValue.arrayUnion([userId])
            : FieldValue.arrayRemove([userId])
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Retrieves chat data by ID with optional local cache lookup.
  ///
  /// This method first checks if the chat exists in the provided [tchatList]
  /// (local cache). If found, it returns immediately without a database call.
  /// If not found locally, it fetches the chat from Firestore.
  ///
  /// Parameters:
  /// - [tchatId]: The unique identifier of the chat to retrieve
  /// - [tchatList]: Optional local list to search first (optimization)
  ///
  /// Returns:
  /// - [TchatModel] if the chat is found (locally or in Firestore)
  /// - null if the chat does not exist
  @override
  Future<TchatModel?> getTchatData(String tchatId,
      [List<TchatModel>? tchatList]) async {
    TchatModel? r =
        tchatList?.firstWhereOrNull((element) => element.id == tchatId);
    if (r != null) return r;

    final doc =
        await FirebaseFirestore.instance.collection("tchat").doc(tchatId).get();
    if (doc.exists) {
      return TchatModel.fromJson(doc.data() ?? {}).copyWith(id: doc.id);
    }

    return null;
  }

  /// Streams the list of chats for the current user in real-time.
  ///
  /// This is the main method for keeping the chat list synchronized with
  /// Firestore. It sets up a real-time listener on the "tchat" collection,
  /// filtered by the current user's participation.
  ///
  /// ## How it works:
  /// 1. Listens to Firestore snapshots for chats where current user is a participant
  /// 2. Handles three types of document changes: added, modified, removed
  /// 3. Manages local cache synchronization for offline support
  /// 4. Fetches user data for all participants in each chat
  ///
  /// ## Visibility Logic:
  /// - Checks if chat was "deleted" by user (soft delete via deletedBy field)
  /// - Only shows chat if there are messages after the user's deletion date
  /// - Respects [showTchatIfNoMessage] config for empty chats
  ///
  /// Parameters:
  /// - [tchatList]: Map of filtered chats (visible to user), respects showIfEmpty and deletion rules
  /// - [allTchats]: Map of ALL chats without any filtering (no showIfEmpty/deletion checks), always synced with Firestore
  /// - [fetchUserData]: Callback to load user profile data for participants
  /// - [notify]: Callback to trigger UI refresh after changes
  /// - [cachedTchatController]: Controller for local cache management
  ///
  /// Returns a [StreamSubscription] that should be cancelled when disposing.
  ///
  @override
  StreamSubscription streamTchatList(
    Map<String, TchatModel> tchatList,
    Map<String, TchatModel> allTchats,
    FutureOr<void> Function(String)? fetchUserData,
    VoidCallback? notify,
    CachedTchatController cachedTchatController,
  ) {
    if (kDebugMode) {
      printDebug(FirebaseAuth.instance.currentUser!.uid);
      final _ = (FirebaseFirestore.instance
              .collection("tchat")
              .where("participants",
                  arrayContains: FirebaseAuth.instance.currentUser!.uid)
              .get())
          .then((value) => printInfo(value.docs.length));
    }

    final showIfEmpty = getTchatBackEndConfig().showTchatIfNoMessage;

    return FirebaseFirestore.instance
        .collection("tchat")
        .where("participants",
            arrayContains: FirebaseAuth.instance.currentUser!.uid)
        .orderBy("lastMessageSentAt", descending: true)
        .snapshots()
        .listen((event) async {
      if (event.docChanges.isEmpty) return;

      for (final docChange in event.docChanges) {
        String docId = docChange.doc.id;
        switch (docChange.type) {
          /// Document Added Event
          /// Handles new chats appearing in the stream (either truly new or from cache)
          case DocumentChangeType.added:
            final data = TchatModel.fromJson(docChange.doc.data() ?? {})
                .copyWith(id: docChange.doc.id);

            // Always store in allTchats without any filtering
            allTchats[docId] = data;

            final isAlreadyExisting = tchatList.containsKey(docId);
            if (isAlreadyExisting) {
              tchatList[docId] = data;
              await backendCacheControllerTchat.save(
                  tchatList[docId]!, docId, tchatList[docId]!.toJson);
              for (var element in tchatList[docId]?.participants ?? []) {
                await fetchUserData?.call(element);
              }
              break;
            }
            final deletedData = data.deletedBy?.firstWhereOrNull(
                (p0) => p0.userId == FirebaseAuth.instance.currentUser!.uid);
            //
            bool? existMessageAfterLastDeletedData = false;
            if (deletedData?.deletedAt != null) {
              final message = await FirebaseFirestore.instance
                  .collection("tchat")
                  .doc(data.id)
                  .collection("messages")
                  .where("sendAt",
                      isGreaterThanOrEqualTo:
                          Timestamp.fromDate(deletedData!.deletedAt!))
                  .get();
              if (message.docs.isNotEmpty) {
                existMessageAfterLastDeletedData = true;
              }
            } else {
              final message = await FirebaseFirestore.instance
                  .collection("tchat")
                  .doc(data.id)
                  .collection("messages")
                  .where("sendAt", isLessThan: Timestamp.now())
                  .get();
              if (message.docs.isNotEmpty) {
                existMessageAfterLastDeletedData = true;
              }
            }
            if (!existMessageAfterLastDeletedData && !showIfEmpty) continue;
            tchatList[docId] = data;
            for (var element in data.participants) {
              await fetchUserData?.call(element);
            }
            await backendCacheControllerTchat.save(data, data.id!, data.toJson);
            break;

          /// Document Modified Event
          /// Handles updates to existing chat metadata (name, participants, etc.)
          case DocumentChangeType.modified:
            final modifiedData = TchatModel.fromJson(docChange.doc.data() ?? {})
                .copyWith(id: docChange.doc.id);

            // Always update in allTchats without any filtering
            allTchats[docId] = modifiedData;

            final exists = tchatList.containsKey(docId);
            if (!exists) {
              final data = modifiedData;
              final deletedDates = List.from(data.deletedBy ?? []);
              deletedDates.sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
              final deletedData = deletedDates.firstWhereOrNull(
                  (p0) => p0.userId == FirebaseAuth.instance.currentUser!.uid);
              bool? existMessageAfterLastDeletedData = false;

              if (deletedData?.deletedAt != null) {
                final message = await FirebaseFirestore.instance
                    .collection("tchat")
                    .doc(data.id)
                    .collection("messages")
                    .where("sendAt",
                        isGreaterThan:
                            Timestamp.fromDate(deletedData!.deletedAt!))
                    .get();
                if (message.docs.isNotEmpty) {
                  existMessageAfterLastDeletedData = true;
                }
              } else {
                final message = await FirebaseFirestore.instance
                    .collection("tchat")
                    .doc(data.id)
                    .collection("messages")
                    .where("sendAt", isLessThanOrEqualTo: Timestamp.now())
                    .get();
                if (message.docs.isNotEmpty) {
                  existMessageAfterLastDeletedData = true;
                }
              }
              if (!existMessageAfterLastDeletedData && !showIfEmpty) {
                await backendCacheControllerTchat.delete(docChange.doc.id);
                continue;
              }
              tchatList[docId] = data;
              for (var element in data.participants) {
                await fetchUserData?.call(element);
              }
              await backendCacheControllerTchat.save(
                  data, data.id!, data.toJson);
              // }
              break;
            }

            if (exists) {
              final data = TchatModel.fromJson(docChange.doc.data() ?? {})
                  .copyWith(id: docChange.doc.id);
              final deletedData = data.deletedBy?.firstWhereOrNull(
                  (p0) => p0.userId == FirebaseAuth.instance.currentUser!.uid);
              bool? existMessageAfterLastDeletedData = false;

              if (deletedData?.deletedAt != null) {
                final message = await FirebaseFirestore.instance
                    .collection("tchat")
                    .doc(data.id)
                    .collection("messages")
                    .where("sendAt",
                        isGreaterThan:
                            Timestamp.fromDate(deletedData!.deletedAt!))
                    .get();
                if (message.docs.isNotEmpty) {
                  existMessageAfterLastDeletedData = true;
                }
              } else {
                final message = await FirebaseFirestore.instance
                    .collection("tchat")
                    .doc(data.id)
                    .collection("messages")
                    .where("sendAt", isLessThanOrEqualTo: Timestamp.now())
                    .get();
                if (message.docs.isNotEmpty) {
                  existMessageAfterLastDeletedData = true;
                }
              }
              if (!existMessageAfterLastDeletedData && !showIfEmpty) {
                tchatList.remove(docId);
                await backendCacheControllerTchat.delete(docChange.doc.id);
                continue;
              }
            }
            tchatList[docId] = TchatModel.fromJson(docChange.doc.data() ?? {})
                .copyWith(id: docChange.doc.id);
            for (var element in tchatList[docId]?.participants ?? []) {
              await fetchUserData?.call(element);
            }
            await backendCacheControllerTchat.save(
                tchatList[docId]!, docId, tchatList[docId]!.toJson);
            break;

          /// Document Removed Event
          /// Handles chat deletion (user removed from participants or chat deleted)
          case DocumentChangeType.removed:
            // Remove from allTchats and tchatList
            allTchats.remove(docId);
            tchatList.remove(docId);
            await backendCacheControllerTchat.delete(docChange.doc.id);
            break;
        }
        // Notify UI after each document change
        notify?.call();
      }
      // Final notification after processing all changes in this snapshot
      notify?.call();
    });
  }

  /// Streams messages for a specific chat in real-time.
  ///
  /// Sets up a real-time listener on the messages sub-collection of a chat.
  /// Messages are ordered by send date and optionally filtered by a minimum date.
  ///
  /// ## Key Features:
  /// - Real-time message synchronization
  /// - Automatic read receipt marking (seenBy, readBy)
  /// - Media auto-download and gallery save (if [autoSaveMedia] is enabled)
  /// - Blocked user filtering
  /// - Local cache management for offline support
  ///
  /// ## Message Visibility:
  /// - Messages from blocked users are filtered out
  /// - Messages marked as deleted by current user are hidden
  /// - Uses [minimalSendingDate] to show only messages after chat "deletion"
  ///
  /// Parameters:
  /// - [tchatId]: The chat ID to stream messages from
  /// - [messageList]: List modified in place with message changes
  /// - [notify]: Callback to trigger UI refresh
  /// - [cachedTchatController]: Controller for cache management
  /// - [minimalSendingDate]: Optional filter to show messages after this date
  /// - [bloquedUsers]: List of blocked user IDs to filter out
  ///
  /// Returns a [StreamSubscription] to be cancelled on dispose.
  ///
  @override
  StreamSubscription streamMessageOfTchat(
    String tchatId,
    List<MessageModel> messageList,
    VoidCallback? notify,
    CachedTchatController cachedTchatController, [
    DateTime? minimalSendingDate,
    List<String> bloquedUsers = const [],
  ]) {
    Query<Map<String, dynamic>>? customQuery;

    // new Firebase version doesn't support null value in where clause (> null)
    if (minimalSendingDate == null) {
      customQuery = FirebaseFirestore.instance
          .collection("tchat")
          .doc(tchatId)
          .collection("messages")
          .orderBy("sendAt");
    } else {
      customQuery = FirebaseFirestore.instance
          .collection("tchat")
          .doc(tchatId)
          .collection("messages")
          .where("sendAt", isGreaterThanOrEqualTo: minimalSendingDate)
          .orderBy("sendAt");
    }

    return customQuery.snapshots().listen((event) async {
      if (event.docChanges.isEmpty) return;

      for (final docChange in event.docChanges) {
        switch (docChange.type) {
          /// Message Added Event
          /// Handles new incoming messages or messages loaded from cache
          case DocumentChangeType.added:
            // Filter out messages from blocked users
            final fromId = docChange.doc.data()?["sendId"] as String?;
            if (bloquedUsers.contains(fromId ?? "")) continue;
            final isAlreadyExisting =
                messageList.any((element) => element.id == docChange.doc.id);
            if (isAlreadyExisting) {
              final index = messageList
                  .indexWhere((element) => element.id == docChange.doc.id);
              if (index == -1) break;
              messageList[index] =
                  MessageModel.fromJson(docChange.doc.data() ?? {})
                      .copyWith(id: docChange.doc.id);
              backendCacheControllerMessage.save(
                  messageList[index],
                  messageList[index].id!,
                  () => {...messageList[index].toJson(), "tchatId": tchatId});
              if (messageList[index].messageType == "media") {
                for (final MediaModel item in messageList[index].media ?? []) {
                  if (item.mediaRelativePath == null || item.mediaUrl == null) {
                    continue;
                  }
                  if (autoSaveMedia) {
                    ImageFileController.downloadFileAndSaveLocally(
                            Uri.parse(item.mediaUrl!), item.mediaRelativePath!)
                        .then((value) async {
                      if (value != null) {
                        await ImageGallerySaverPlus.saveImage(
                            File(value).readAsBytesSync());
                      }
                    });

                    if (item.videoThumbnailRelativePath != null &&
                        item.videoThumbnail != null) {
                      ImageFileController.downloadFileAndSaveLocally(
                          Uri.parse(item.videoThumbnail!),
                          item.videoThumbnailRelativePath!);
                    }
                  }
                }
              }
              break;
            }

            final data = MessageModel.fromJson(docChange.doc.data() ?? {})
                .copyWith(id: docChange.doc.id);
            if (data.deleteBy
                .contains(FirebaseAuth.instance.currentUser!.uid)) {
              continue;
            }

            messageList.add(data);

            backendCacheControllerMessage.save(
                data, data.id!, () => {...data.toJson(), "tchatId": tchatId});
            if (data.messageType == "media") {
              for (final MediaModel item in data.media ?? []) {
                if (item.mediaRelativePath == null || item.mediaUrl == null) {
                  continue;
                }
                if (autoSaveMedia) {
                  await ImageFileController
                          .downloadFileAndSaveLocallyAndCheckIfExists(
                              Uri.parse(item.mediaUrl!),
                              item.mediaRelativePath!)
                      .then((value) async {
                    if (value != null && value.value2 == false) {
                      if (item.mediaType == AssetType.image) {
                        await ImageGallerySaverPlus.saveImage(
                            File(value.value1).readAsBytesSync());
                      } else {
                        await ImageGallerySaverPlus.saveFile(value.value1);
                      }
                    }
                  });

                  if (item.videoThumbnailRelativePath != null &&
                      item.videoThumbnail != null) {
                    await ImageFileController.downloadFileAndSaveLocally(
                        Uri.parse(item.videoThumbnail!),
                        item.videoThumbnailRelativePath!);
                  }
                }
              }
            }

            if (!data.readBy.contains(FirebaseAuth.instance.currentUser!.uid)) {
              docChange.doc.reference.update({
                "seenBy": FieldValue.arrayUnion(
                    [FirebaseAuth.instance.currentUser!.uid]),
                "readBy": FieldValue.arrayUnion(
                    [FirebaseAuth.instance.currentUser!.uid]),
              });

              data.media?.forEach((element) {
                if (element.mediaType == AssetType.image) {
                  // GallerySaver.saveImage(element.mediaUrl)
                }
              });
            }

            break;

          /// Message Modified Event
          /// Handles edits, reactions, read receipts, or soft deletes
          case DocumentChangeType.modified:
            // Filter out messages from blocked users
            final fromId = docChange.doc.data()?["sendId"] as String?;
            if (bloquedUsers.contains(fromId ?? "")) continue;
            final index = messageList
                .indexWhere((element) => element.id == docChange.doc.id);
            if (index == -1) break;
            final data = MessageModel.fromJson(docChange.doc.data() ?? {})
                .copyWith(id: docChange.doc.id);
            if (data.deleteBy
                .contains(FirebaseAuth.instance.currentUser!.uid)) {
              messageList
                  .removeWhere((element) => element.id == docChange.doc.id);
              backendCacheControllerMessage.delete(docChange.doc.id);
              break;
            }
            messageList[index] = data;
            backendCacheControllerMessage.save(
                messageList[index],
                messageList[index].id!,
                () => {...messageList[index].toJson(), "tchatId": tchatId});
            break;

          /// Message Removed Event
          /// Handles hard deletion of messages from Firestore
          case DocumentChangeType.removed:
            // Remove message from local list and cache
            messageList
                .removeWhere((element) => element.id == docChange.doc.id);
            backendCacheControllerMessage.delete(docChange.doc.id);
            break;
        }
        notify?.call();
      }
    });
  }

  /// Creates a new chat conversation (one-to-one or group).
  ///
  /// ## One-to-One Chat:
  /// - ID format: "{sortedUserId1}_{sortedUserId2}" (deterministic)
  /// - Requires [userId1] and [userId2]
  /// - Admin is set to userId1
  ///
  /// ## Group Chat:
  /// - ID format: "{creatorId}_{uuid}" or custom [groupeId]
  /// - Requires [creatorId] and at least 1 participant
  /// - Supports custom [tchatName]
  ///
  /// Parameters:
  /// - [tchatType]: Type of chat (oneToOne or group)
  /// - [userId1]: First user ID (required for one-to-one)
  /// - [userId2]: Second user ID (required for one-to-one)
  /// - [creatorId]: Creator's user ID (required for group)
  /// - [groupeId]: Optional custom group ID
  /// - [tchatName]: Optional group name (defaults to translated "new-group")
  /// - [participants]: List of participant IDs (required for group)
  ///
  /// Returns the chat ID on success, null on failure.
  @override
  Future<String?> createTchat(TchatType tchatType,
      {String? userId1,
      String? userId2,
      String? creatorId,
      String? groupeId,
      String? tchatName,
      List<String>? participants}) async {
    final showIfEmpty = getTchatBackEndConfig().showTchatIfNoMessage;
    try {
      if (tchatType == TchatType.group) {
        assert(
          tchatType == TchatType.group &&
              (participants?.length ?? 0) >= 1 &&
              creatorId != null,
          "To create a group chat, you must provide at least 1 participant and a creatorId",
        );
      }

      final Map<String, dynamic> payload = {
        "type": enumToString(tchatType),
        "lastMessageSentAt": FieldValue.serverTimestamp(),
        "isGroup": tchatType == TchatType.group,
      };
      String id = "";

      if (tchatType == TchatType.oneToOne) {
        assert(userId1 != null && userId2 != null,
            "To create a OneToOne chat, you must provide both userIds");
        List<String> combin_ids = [userId1!, userId2!].toList();
        combin_ids.sort();
        id = "${combin_ids.first}_${combin_ids[1]}";
        final restrictedAccessEnabled = getTchatFrontEndConfig()
            .message
            .restrictedStateConfig
            .enableRestrictedAccess;
        payload.addAll({
          "participants": [userId1, userId2],
          "adminId": userId1,
          "restrictTchatUntilAccepted": restrictedAccessEnabled,
          if (restrictedAccessEnabled) "restrictedAccessRequesterId": userId1,
          if (restrictedAccessEnabled)
            "restrictedAccessPendingForUserId": userId2,
          // avoid to have notif when another user create a new tchat and no message is sent
          if (!showIfEmpty) "lastMessageSeenBy": [userId2],
        });
      } else if (tchatType == TchatType.group) {
        assert(creatorId != null,
            "To create a Group chat, you must provide the creator's ID");
        final uuid = const Uuid().v1();
        id = groupeId ?? "${creatorId!}_$uuid";
        payload.addAll({
          "participants": participants,
          "id": id,
          "adminId": creatorId,
          "tchatName": tchatName ?? "package.tchat.new-group".tr(),
        });
      }

      await FirebaseFirestore.instance.collection("tchat").doc(id).set(payload);

      return id;
    } catch (e) {
      printExcept(e);
      return null;
    }
  }

  /// Handles the top action event on the chat list screen.
  ///
  /// This method is intended for custom actions (e.g., create new chat button).
  /// Currently not implemented - override in subclass or implement as needed.
  @override
  FutureOr<void> tchatListTopActionEvent(BuildContext context) {
    throw UnimplementedError();
  }

  /// Fetches user data from Firestore by user ID.
  ///
  /// Retrieves the complete user document from the "users" collection.
  ///
  /// Parameters:
  /// - [userId]: The unique identifier of the user
  ///
  /// Returns a Map containing the user's data, or empty map if not found.
  @override
  Future<Map<String, dynamic>> getUserData(String userId) async {
    return await FirebaseFirestore.instance
        .collection("users")
        .doc(userId)
        .get()
        .then((value) async {
      return value.data() ?? {};
    });
  }

  /// Opens an existing chat conversation screen.
  ///
  /// Initializes the message provider with the chat ID and navigates
  /// to the chat detail screen using AutoRouter.
  ///
  /// Parameters:
  /// - [context]: BuildContext for navigation
  /// - [ref]: WidgetRef to access providers
  /// - [tchat]: The chat model containing the chat ID
  ///
  /// Throws assertion error if tchat.id is null.
  @override
  Future<void> openTchat(
      BuildContext context, WidgetRef ref, TchatModel tchat) async {
    assert(tchat.id != null, "Chat ID must be provided");

    ref.read(messageListProvider).init(tchat.id!);
    await AutoRouter.of(context).pushNamed("app/tchat/${tchat.id}");
    return;
  }

  /// Opens or creates a one-to-one chat between two users.
  ///
  /// This method first checks if a chat already exists between the two users.
  /// If not, it creates a new one. Then navigates to the chat screen.
  ///
  /// Parameters:
  /// - [context]: BuildContext for navigation
  /// - [ref]: WidgetRef to access providers
  /// - [userId1]: First user's ID
  /// - [userId2]: Second user's ID
  /// - [beforeRedirection]: Optional callback executed before navigation
  ///
  /// Returns true if successful, false on any error.
  Future<bool> openOTOchat(
      BuildContext context, WidgetRef ref, String userId1, String userId2,
      {Function(String tchatId)? beforeRedirection}) async {
    try {
      String? id;
      DocumentReference<Object?>? tchatRef = await tchatExist(
          TchatType.oneToOne,
          userId: userId1,
          otherUserId: userId2);
      if (tchatRef == null) {
        String? idTchat = await createTchat(TchatType.oneToOne,
            userId1: userId1, userId2: userId2);
        id = idTchat;
      } else {
        id = tchatRef.id;
      }
      if (id == null) return false;
      ref.read(messageListProvider).init(id);
      await beforeRedirection?.call(id);
      if (context.mounted) {
        await AutoRouter.of(context).pushNamed("app/tchat/$id");
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Marks the chat's last message as read by the current user.
  ///
  /// Adds the current user's ID to the "lastMessageSeenBy" array,
  /// which is used to track unread status in the chat list.
  ///
  /// Parameters:
  /// - [tchatId]: The ID of the chat to mark as read
  @override
  Future<void> setLastMessageRead(String tchatId) async {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;
    if (currentUid == null) return;

    try {
      await FirebaseFirestore.instance.collection("tchat").doc(tchatId).update({
        "lastMessageSeenBy": FieldValue.arrayUnion([currentUid])
      });
    } on FirebaseException catch (e) {
      if (e.code == "not-found") return;
      rethrow;
    }
  }

  /// Uploads media assets to Firebase Storage and updates message with URLs.
  ///
  /// This method handles the upload of images, videos, and other media files
  /// associated with a message. After upload, it updates the message document
  /// with the permanent download URLs.
  ///
  /// ## Upload Process:
  /// 1. Uploads all assets to Firebase Storage via [uploadListOfAssetsAndBytesToFirebase]
  /// 2. Retrieves the current message from Firestore
  /// 3. Updates each media item with its download URL and video thumbnail
  /// 4. Saves the updated message back to Firestore
  ///
  /// Parameters:
  /// - [assets]: List of tuples containing (mediaId, Either<AssetFile, Bytes>)
  /// - [tchatId]: The chat ID containing the message
  /// - [messageId]: The message ID to update with URLs
  /// - [onSuccess]: Optional callback with list of (mediaId, url) tuples
  /// - [onError]: Optional error callback
  @override
  void uploadListOfAssetFileToDatabase(
    List<dz.Tuple2<String, dz.Either<MultiPickedAsset, Uint8List>>> assets,
    String tchatId,
    String messageId, {
    void Function(List<dz.Tuple2<String, String>> p1)? onSuccess,
    void Function(Object p1)? onError,
  }) async {
    final Map<String, dynamic>? result =
        await uploadListOfAssetsAndBytesToFirebase(tchatId, assets);
    final List<Map<String, dynamic>>? items =
        (result?["data"] as List<dynamic>?)
            ?.map((e) => e as Map<String, dynamic>)
            .toList();

    final messageData = (await FirebaseFirestore.instance
        .collection("tchat")
        .doc(tchatId)
        .collection("messages")
        .doc(messageId)
        .get());
    if (!messageData.exists) return;
    MessageModel model =
        MessageModel.fromJson(messageData.data() ?? {}).copyWith(id: messageId);
    final List<MediaModel> media = List.from(model.media ?? []);
    for (final item in items ?? []) {
      final index =
          media.indexWhere((element) => element.id == item["idInMessage"]);
      if (index == -1) continue;
      media[index] = media[index].copyWith(
          mediaUrl: item["url"], videoThumbnail: item["videoThumbnail"]);
    }
    model = model.copyWith(media: media);
    await FirebaseFirestore.instance
        .collection("tchat")
        .doc(tchatId)
        .collection("messages")
        .doc(messageId)
        .update(model.toJson());
  }

  // // void uploadListOfAssetFileToDatabaseX(
  // //   List<dz.Tuple2<String, dz.Either<AssetEntity, Uint8List>>> assets,
  // //   String tchatId,
  // //   String messageId, {
  // //   void Function(List<dz.Tuple2<String, String>> p1)? onSuccess,
  // //   void Function(Object p1)? onError,
  // // }) async {
  // //   final Map<String, dynamic> json = {
  // //     "tchatId": tchatId,
  // //     "assets": assets
  // //         .map((e) => {"idInMessage": e.value1, "assetId": e.value2.id})
  // //         .toList(),
  // //   };

  // //   final String? encodedJson =
  // //       await uploadListOfAssetFileToFirebase(jsonEncode(json));


  // //   if (encodedJson == null) return;

  // //   final data = jsonDecode(encodedJson) as Map<String, dynamic>;
  // //   final List<Map<String, dynamic>>? items = (data["data"] as List<dynamic>?)
  // //       ?.map((e) => e as Map<String, dynamic>)
  // //       .toList();
  // //   final messageData = (await FirebaseFirestore.instance
  // //       .collection("tchat")
  // //       .doc(tchatId)
  // //       .collection("messages")
  // //       .doc(messageId)
  // //       .get());
  // //   if (!messageData.exists) return;
  // //   MessageModel model =
  // //       MessageModel.fromJson(messageData.data() ?? {}).copyWith(id: messageId);
  // //   final List<MediaModel> media = List.from(model.media ?? []);
  // //   for (final item in items ?? []) {
  // //     final index =
  // //         media.indexWhere((element) => element.id == item["idInMessage"]);
  // //     if (index == -1) continue;
  // //     media[index] = media[index].copyWith(
  // //         mediaUrl: item["url"], videoThumbnail: item["videoThumbnail"]);
  // //   }
  // //   model = model.copyWith(media: media);
  // //   await FirebaseFirestore.instance
  // //       .collection("tchat")
  // //       .doc(tchatId)
  // //       .collection("messages")
  // //       .doc(messageId)
  // //       .update(model.toJson());
  // // }

  /// Checks if a chat already exists between users or with a group ID.
  ///
  /// For one-to-one chats, checks both possible ID combinations since
  /// historical data may use either order (userId1_userId2 or userId2_userId1).
  ///
  /// ## ID Generation Logic:
  /// - OneToOne: Sorts user IDs and joins with underscore
  /// - Group: Uses the provided groupeId directly
  ///
  /// Parameters:
  /// - [type]: Chat type (oneToOne or group)
  /// - [userId]: First user ID (required for oneToOne)
  /// - [otherUserId]: Second user ID (required for oneToOne)
  /// - [groupeId]: Group ID (required for group type)
  ///
  /// Returns [DocumentReference] if chat exists, null otherwise.
  @override
  Future<DocumentReference?> tchatExist(TchatType type,
      {String? userId, String? otherUserId, String? groupeId}) async {
    if (type == TchatType.oneToOne) {
      assert(userId != null && otherUserId != null,
          "To check OneToOne chat existence, both userIds are required");
    } else if (type == TchatType.group) {
      assert(groupeId != null,
          "To check Group chat existence, the groupId is required");
    }

    String id = TchatType.group == type ? groupeId! : "";
    if (type == TchatType.oneToOne) {
      List<String> combin_ids = [userId!, otherUserId!].toList();
      combin_ids.sort();
      id = "${combin_ids.first}_${combin_ids[1]}";
    }
    final r =
        await FirebaseFirestore.instance.collection("tchat").doc(id).get();
    if (!r.exists && type == TchatType.oneToOne) {
      final id2 =
          type == TchatType.oneToOne ? "${otherUserId!}_${userId!}" : groupeId!;
      final r2 =
          await FirebaseFirestore.instance.collection("tchat").doc(id2).get();
      if (r2.exists) return r2.reference;
    }
    return r.exists ? r.reference : null;
  }

  /// Loads a chat model directly from Firestore by ID.
  ///
  /// Simple direct fetch without cache lookup. Useful when you need
  /// fresh data or the chat isn't in the local cache.
  ///
  /// Parameters:
  /// - [tchatId]: The unique identifier of the chat to load
  ///
  /// Returns [TchatModel] if found, null if the document doesn't exist.
  @override
  Future<TchatModel?> loadTchatFromId(String tchatId) async {
    final ref =
        await FirebaseFirestore.instance.collection("tchat").doc(tchatId).get();
    if (!ref.exists) return null;
    return TchatModel.fromJson(ref.data() ?? {}).copyWith(id: ref.id);
  }
}
