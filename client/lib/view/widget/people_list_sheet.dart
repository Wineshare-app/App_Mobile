import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/view/widget/network_user_row.dart';

/// Liste affichée par la feuille : mes amis, ou mes abonnés / mes abonnements (bascule en haut de la feuille).
enum PeopleKind { friends, followers, following }

/// Uids de `users/{moi}/{followers|following}`, les plus récents en tête. Les règles ne lisent que MES arêtes : la feuille n'existe
/// donc que sur mon propre profil.
final followEdgesProvider = StreamProvider.autoDispose.family<List<String>, PeopleKind>((ref, kind) {
  final me = ref.watch(myUidProvider);
  if (me == null || kind == PeopleKind.friends) return Stream.value(const <String>[]);
  final col = kind == PeopleKind.followers ? FsCollections.followers : FsCollections.following;
  return FirebaseFirestore.instance
      .collection(FsCollections.users)
      .doc(me)
      .collection(col)
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => [for (final d in s.docs) d.id]);
});

/// « Amis » / « Abonnés » / « Abonnements » : feuille ouverte en touchant les stats de mon profil.
Future<void> showPeopleSheet(BuildContext context, PeopleKind kind) => showWsBottomSheet<void>(
      context,
      title: switch (kind) {
        PeopleKind.friends => 'app.user-profile.people.friends'.tr(),
        _ => 'app.user-profile.people.followers-title'.tr(),
      },
      child: Builder(
        builder: (sheet) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * .65),
          child: PeopleList(initial: kind, onOpen: (uid) {
            Navigator.of(sheet).pop();
            context.router.root.push(UserProfileRoute(uid: uid));
          }),
        ),
      ),
    );

class PeopleList extends HookConsumerWidget {
  final PeopleKind initial;
  final void Function(String uid) onOpen;
  const PeopleList({super.key, required this.initial, required this.onOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = useState(initial);
    final me = ref.watch(myUidProvider) ?? '';
    final tabs = kind.value == PeopleKind.friends
        ? null
        : WsSectionTabs(
            labels: ['app.user-profile.people.followers'.tr(), 'app.user-profile.people.following'.tr()],
            index: kind.value == PeopleKind.followers ? 0 : 1,
            onChanged: (i) => kind.value = i == 0 ? PeopleKind.followers : PeopleKind.following,
            style: WsSectionTabsStyle.profile,
          );
    final Widget body;
    if (kind.value == PeopleKind.friends) {
      body = ref.watch(friendsProvider).when(
            loading: () => const _Center(child: CircularProgressIndicator()),
            error: (_, _) => _Empty(icon: Iconsax.warning_2, text: 'app.user-profile.people.error'.tr()),
            data: (List<Friendship> friends) => friends.isEmpty
                ? _Empty(icon: Iconsax.people, text: 'app.user-profile.people.empty-friends'.tr())
                : _Rows([for (final f in friends) f.other(me)], onOpen),
          );
    } else {
      body = ref.watch(followEdgesProvider(kind.value)).when(
            loading: () => const _Center(child: CircularProgressIndicator()),
            error: (_, _) => _Empty(icon: Iconsax.warning_2, text: 'app.user-profile.people.error'.tr()),
            data: (uids) => uids.isEmpty
                ? _Empty(icon: Iconsax.people, text: (kind.value == PeopleKind.followers ? 'app.user-profile.people.empty-followers' : 'app.user-profile.people.empty-following').tr())
                : _Rows(uids, onOpen),
          );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (tabs != null) ...[tabs, sh(8)],
      Flexible(child: body),
    ]);
  }
}

class _Rows extends StatelessWidget {
  final List<String> uids;
  final void Function(String uid) onOpen;
  const _Rows(this.uids, this.onOpen);

  @override
  Widget build(BuildContext context) => ListView(shrinkWrap: true, children: [
        for (final uid in uids) NetworkUserRow(key: ValueKey(uid), uid: uid, onTap: () => onOpen(uid)),
      ]);
}

class _Center extends StatelessWidget {
  final Widget child;
  const _Center({required this.child});
  @override
  Widget build(BuildContext context) => Padding(padding: EdgeInsets.symmetric(vertical: formatHeight(32)), child: Center(child: child));
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Empty({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) => _Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: WsColor.navy65, size: formatWidth(32)),
          sh(8),
          Text(text, textAlign: TextAlign.center, style: WsText.postMeta),
        ]),
      );
}
