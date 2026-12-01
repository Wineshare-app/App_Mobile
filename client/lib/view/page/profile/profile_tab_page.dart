import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/view/page/profile/user_profile_page.dart';
import 'package:wineshare/view/widget/guest_wall.dart';

/// Onglet « Profil » du shell : le profil de l'utilisateur connecté, ou le mur de connexion pour un invité
/// (aucun profil sans uid).
class ProfileTabPage extends ConsumerWidget {
  const ProfileTabPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(myUidProvider);
    if (me == null) return Scaffold(backgroundColor: WsColor.feedBackground, body: GuestWall(title: 'app.tabs.profile'.tr()));
    return UserProfilePage(uid: me, asTab: true);
  }
}
