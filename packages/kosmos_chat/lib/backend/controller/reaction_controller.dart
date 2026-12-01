import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/kosmos_chat_backend.dart';

/// Contrôleur pour gérer les réactions sur les messages.
/// Gère l'ajout et la suppression des réactions de manière optimistic.
class ReactionController {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Ajoute ou retire une réaction sur un message.
  ///
  /// [tchat] - Le tchat contenant le message
  /// [message] - Le message cible
  /// [emoji] - L'emoji de la réaction
  /// [isAdding] - true pour ajouter, false pour retirer
  static Future<void> toggleReaction({
    required BuildContext context,
    required WidgetRef ref,
    required TchatModel tchat,
    required MessageModel message,
    required String emoji,
    required bool isAdding,
  }) async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null || message.id == null || tchat.id == null) return;

    try {
      // react
      final messageRef = _firestore
          .collection('tchat')
          .doc(tchat.id)
          .collection('messages')
          .doc(message.id);

      // Récupérer les réactions actuelles
      final doc = await messageRef.get();
      if (!doc.exists) return;

      List<Map<String, dynamic>> currentReactions = [];
      final data = doc.data();
      if (data != null && data['reactions'] != null) {
        currentReactions = List<Map<String, dynamic>>.from(data['reactions']);
      }

      // Trouver ou créer la réaction pour cet emoji
      int reactionIndex =
          currentReactions.indexWhere((r) => r['emoji'] == emoji);

      if (isAdding) {
        // IMPORTANT: Un utilisateur ne peut avoir qu'une seule réaction par message
        // Retirer l'utilisateur de toutes les autres réactions d'abord
        for (int i = currentReactions.length - 1; i >= 0; i--) {
          List<String> userIds =
              List<String>.from(currentReactions[i]['userIds'] ?? []);
          if (userIds.contains(userId)) {
            userIds.remove(userId);
            if (userIds.isEmpty) {
              currentReactions.removeAt(i);
            } else {
              currentReactions[i]['userIds'] = userIds;
            }
          }
        }

        // Recalculer l'index après avoir potentiellement modifié la liste
        reactionIndex = currentReactions.indexWhere((r) => r['emoji'] == emoji);

        if (reactionIndex >= 0) {
          // L'emoji existe, ajouter l'utilisateur
          List<String> userIds = List<String>.from(
              currentReactions[reactionIndex]['userIds'] ?? []);
          userIds.add(userId);
          currentReactions[reactionIndex]['userIds'] = userIds;
        } else {
          // Créer une nouvelle réaction
          currentReactions.add({
            'emoji': emoji,
            'userIds': [userId],
          });
        }
      } else {
        // Retirer la réaction
        if (reactionIndex >= 0) {
          List<String> userIds = List<String>.from(
              currentReactions[reactionIndex]['userIds'] ?? []);
          userIds.remove(userId);

          if (userIds.isEmpty) {
            // Supprimer complètement cette réaction si plus personne n'a réagi
            currentReactions.removeAt(reactionIndex);
          } else {
            currentReactions[reactionIndex]['userIds'] = userIds;
          }
        }
      }

      // Mettre à jour en base
      await messageRef.update({'reactions': currentReactions});
    } catch (e) {
      printExcept('Error toggling reaction: $e');
    }
  }

  /// Méthode utilitaire pour créer le callback de configuration
  static Future<void> defaultReactionCallback(
    BuildContext context,
    WidgetRef ref,
    TchatModel tchat,
    MessageModel message,
    String emoji,
    bool isAdding,
  ) async {
    await toggleReaction(
      context: context,
      ref: ref,
      tchat: tchat,
      message: message,
      emoji: emoji,
      isAdding: isAdding,
    );
  }
}
