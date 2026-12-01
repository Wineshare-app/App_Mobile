import 'package:cached_network_image/cached_network_image.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:kosmos_chat/backend/provider/tchat_user_data.dart';
import 'package:kosmos_chat/kosmos_chat.dart';

/// Modal affichant les utilisateurs qui ont réagi à un message
/// avec des tabs pour chaque emoji
class ReactionUsersModal extends HookConsumerWidget {
  final MessageModel message;
  final String? initialEmoji;
  final ReactionModalThemeData? theme;
  final String? themeName;

  const ReactionUsersModal({
    super.key,
    required this.message,
    this.initialEmoji,
    this.theme,
    this.themeName,
  });

  /// Affiche le modal
  static Future<void> show(
    BuildContext context,
    MessageModel message, {
    String? initialEmoji,
    ReactionModalThemeData? theme,
    String? themeName,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ReactionUsersModal(
        message: message,
        initialEmoji: initialEmoji,
        theme: theme,
        themeName: themeName,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactions =
        message.reactions.where((r) => r.userIds.isNotEmpty).toList();

    if (reactions.isEmpty) {
      return const SizedBox.shrink();
    }

    final ReactionModalThemeData themeData = loadThemeData(
      theme,
      themeName ?? "reaction_modal",
      () => kDefaultReactionModalThemeData,
      isDark: ref.watch(isDarkModeProvider).isDarkMode,
    );

    // Trouver l'index initial du tab
    int initialIndex = 0;
    if (initialEmoji != null) {
      final idx = reactions.indexWhere((r) => r.emoji == initialEmoji);
      if (idx >= 0) initialIndex = idx;
    }

    return DraggableScrollableSheet(
      initialChildSize: 0.5,
      minChildSize: 0.3,
      maxChildSize: 0.8,
      builder: (context, scrollController) {
        return Container(
          decoration: themeData.containerDecoration ??
              BoxDecoration(
                color: themeData.backgroundColor ??
                    Theme.of(context).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
          child: Column(
            children: [
              // Handle
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: themeData.handleWidth ?? 40,
                height: themeData.handleHeight ?? 4,
                decoration: BoxDecoration(
                  color: themeData.handleColor ?? Colors.grey[400],
                  borderRadius:
                      BorderRadius.circular(themeData.handleRadius ?? 2),
                ),
              ),
              // Titre
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Réactions',
                  style: themeData.titleStyle ??
                      Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                ),
              ),
              // Tabs et contenu
              Expanded(
                child: DefaultTabController(
                  length: reactions.length,
                  initialIndex: initialIndex,
                  child: Column(
                    children: [
                      // Tab bar avec les emojis
                      TabBar(
                        isScrollable: true,
                        labelColor: themeData.selectedTabLabelColor ??
                            Theme.of(context).primaryColor,
                        unselectedLabelColor:
                            themeData.unselectedTabLabelColor ?? Colors.grey,
                        indicatorColor: themeData.tabIndicatorColor ??
                            Theme.of(context).primaryColor,
                        tabs: reactions.map((reaction) {
                          return Tab(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  reaction.emoji,
                                  style: TextStyle(
                                      fontSize: themeData.tabEmojiSize ?? 20),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  reaction.userIds.length.toString(),
                                  style: themeData.tabCountStyle ??
                                      const TextStyle(fontSize: 14),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                      // Liste des utilisateurs par tab
                      Expanded(
                        child: TabBarView(
                          children: reactions.map((reaction) {
                            return _UserList(
                              userIds: reaction.userIds,
                              scrollController: scrollController,
                              themeData: themeData,
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Liste des utilisateurs qui ont réagi
class _UserList extends HookConsumerWidget {
  final List<String> userIds;
  final ScrollController scrollController;
  final ReactionModalThemeData themeData;

  const _UserList({
    required this.userIds,
    required this.scrollController,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userListProvider = ref.watch(tchatUserListProvider);

    return ListView.builder(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: userIds.length,
      itemBuilder: (context, index) {
        final userId = userIds[index];
        final user = userListProvider.getById(userId);

        // Charger les données utilisateur si non disponibles
        // addUserToList appelle notifyListeners() donc l'UI se mettra à jour
        if (user == null) {
          ref.read(tchatUserListProvider).addUserToList(userId);
          // Afficher un placeholder de chargement
          return _LoadingUserTile(themeData: themeData);
        }

        return _UserTile(
          user: user,
          userId: userId,
          themeData: themeData,
        );
      },
    );
  }
}

/// Placeholder de chargement pour un utilisateur
class _LoadingUserTile extends StatelessWidget {
  final ReactionModalThemeData themeData;

  const _LoadingUserTile({required this.themeData});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: themeData.userTileDecoration,
      child: ListTile(
        leading: CircleAvatar(
          radius: (themeData.avatarSize ?? 40) / 2,
          backgroundColor: themeData.avatarBackgroundColor ?? Colors.grey[300],
          child: const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
        title: Container(
          height: 14,
          width: 100,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(4),
          ),
        ),
      ),
    );
  }
}

/// Tile affichant un utilisateur
class _UserTile extends StatelessWidget {
  final SocialUser user;
  final String userId;
  final ReactionModalThemeData themeData;

  const _UserTile({
    required this.user,
    required this.userId,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = user.pseudo ?? user.firstname;
    final imageUrl = user.userProfileImage?.compressedUrl ??
        user.userProfileImage?.url ??
        user.profileImage;

    return Container(
      decoration: themeData.userTileDecoration,
      child: ListTile(
        leading: CircleAvatar(
          radius: (themeData.avatarSize ?? 40) / 2,
          backgroundColor: themeData.avatarBackgroundColor ?? Colors.grey[300],
          backgroundImage:
              imageUrl != null ? CachedNetworkImageProvider(imageUrl) : null,
          child: imageUrl == null
              ? Icon(
                  Icons.person,
                  color: themeData.defaultUserIconColor ?? Colors.grey[600],
                )
              : null,
        ),
        title: Text(
          displayName,
          style: themeData.userNameStyle ??
              const TextStyle(
                fontWeight: FontWeight.w500,
              ),
        ),
      ),
    );
  }
}
