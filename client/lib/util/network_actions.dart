import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:iconsax/iconsax.dart';
import 'package:wineshare/model/friendship.dart';
import 'package:wineshare/provider/network_provider.dart';
import 'package:wineshare/repository/friend_repository.dart';

/// Ce qu'une action lit de `ref`, capturé avant tout `await` : l'onglet peut être démonté en cours de route
/// (changement d'onglet pendant « Envoyer N invitations »), et un `WidgetRef` libéré lève à la lecture.
typedef _Ctx = ({String me, String myName, FriendRepository repo, StateController<Set<String>> busy});

/// Gestes de « Mon réseau » (spec réseau §3.3) : repository, push au destinataire, toast. Les pushs vivent
/// ici et non dans le repository, qui reste testable sur FakeFirebaseFirestore. Pendant une action, l'uid
/// est dans `networkBusyProvider` : sa ligne est désactivée. Sans compte connecté : rien à faire.
abstract final class NetworkActions {
  static const _k = 'app.messages.network';

  static Future<void> invite(WidgetRef ref, String uid) async {
    final c = _ctx(ref);
    if (c == null) return;
    final status = await _run(c, [uid], () => c.repo.invite(c.me, uid));
    if (status == FriendStatus.sent) _pushRequest(c, uid);
    if (status == FriendStatus.friends) {
      EasyLoading.showSuccess('$_k.accepted-toast'.tr());
      _pushAccepted(c, uid);
    }
  }

  /// Sélection multiple de p-075 : invitations en série, un push par invitation écrite, un seul toast.
  /// `none` (déjà envoyée ou déjà amis) n'est ni un succès ni un échec.
  static Future<void> inviteAll(WidgetRef ref, List<String> uids) async {
    final c = _ctx(ref);
    if (c == null) return;
    var done = 0, failed = 0;
    await _run(c, uids, () async {
      for (final uid in uids) {
        try {
          final status = await c.repo.invite(c.me, uid);
          if (status == FriendStatus.sent) _pushRequest(c, uid);
          if (status == FriendStatus.friends) _pushAccepted(c, uid);
          if (status != FriendStatus.none) done++;
        } catch (e) {
          debugPrint('réseau : invitation de $uid impossible ($e)');
          failed++;
        }
      }
    });
    if (done > 0) EasyLoading.showSuccess('$_k.sent-toast'.plural(done));
    if (failed > 0) EasyLoading.showError('$_k.action-failed'.tr());
  }

  static Future<void> resend(WidgetRef ref, String uid) async {
    final c = _ctx(ref);
    if (c == null) return;
    final ok = await _run(c, [uid], () => c.repo.resend(c.me, uid));
    if (ok == true) _pushRequest(c, uid);
    if (ok == false) EasyLoading.showInfo('$_k.gone'.tr());
  }

  /// `true` si l'invitation n'est plus en attente (acceptée, ou déjà disparue) : la carte de notification
  /// qui la portait peut alors partir. `false` sur échec ou sans compte.
  static Future<bool> accept(WidgetRef ref, String uid) async {
    final c = _ctx(ref);
    if (c == null) return false;
    final ok = await _run(c, [uid], () => c.repo.accept(c.me, uid));
    if (ok == false) EasyLoading.showInfo('$_k.gone'.tr());
    if (ok != true) return ok == false;
    EasyLoading.showSuccess('$_k.accepted-toast'.tr());
    _pushAccepted(c, uid);
    return true;
  }

  /// Refuser une invitation reçue : le serveur la supprime et notifie l'expéditeur (« a refusé votre demande d'ami »), sans push.
  /// `true` si elle n'est plus en attente ; `false` sur échec ou sans compte.
  static Future<bool> decline(WidgetRef ref, String uid) async {
    final c = _ctx(ref);
    if (c == null) return false;
    final done = await _run(c, [uid], () async {
      await c.repo.decline(uid);
      return true;
    });
    return done ?? false;
  }

  /// Annuler une invitation envoyée : la relation disparaît, sans notification ni push (spec §1.2 point 10).
  /// `true` si elle n'existe plus ; `false` sur échec ou sans compte.
  static Future<bool> unlink(WidgetRef ref, String uid) async {
    final c = _ctx(ref);
    if (c == null) return false;
    final done = await _run(c, [uid], () async {
      await c.repo.unlink(c.me, uid);
      return true;
    });
    return done ?? false;
  }

  static Future<void> remove(BuildContext context, WidgetRef ref, String uid, String name) async {
    final c = _ctx(ref);
    if (c == null) return;
    final ok = await showWsConfirmDialog(
      context,
      icon: Iconsax.profile_remove,
      title: '$_k.remove-title'.tr(namedArgs: {'name': name}),
      message: '$_k.remove-message'.tr(),
      confirmLabel: '$_k.remove-confirm'.tr(),
      cancelLabel: 'utils.cancel'.tr(),
      destructive: true,
    );
    if (ok) await _run(c, [uid], () => c.repo.unlink(c.me, uid));
  }

  static _Ctx? _ctx(WidgetRef ref) {
    final me = ref.read(myUidProvider);
    if (me == null) return null;
    final user = ref.read(userProvider).user;
    final first = user?.firstname?.trim() ?? '';
    return (me: me, myName: first.isNotEmpty ? first : (user?.pseudo ?? ''), repo: ref.read(friendRepositoryProvider), busy: ref.read(networkBusyProvider.notifier));
  }

  /// [uids] occupés le temps de [action] ; `null` en cas d'échec, avec le toast d'erreur.
  static Future<T?> _run<T>(_Ctx c, List<String> uids, Future<T> Function() action) async {
    c.busy.state = {...c.busy.state, ...uids};
    try {
      return await action();
    } catch (e) {
      debugPrint('réseau : action impossible ($e)');
      EasyLoading.showError('$_k.action-failed'.tr());
      return null;
    } finally {
      c.busy.state = {...c.busy.state}..removeAll(uids);
    }
  }

  static void _pushRequest(_Ctx c, String to) =>
      _push(c, to, type: 'friend_request', title: '$_k.push.request-title'.tr(), body: '$_k.push.request-body'.tr(args: [c.myName]));

  static void _pushAccepted(_Ctx c, String to) =>
      _push(c, to, type: 'friend_accepted', title: '$_k.push.accepted-title'.tr(), body: '$_k.push.accepted-body'.tr(args: [c.myName]));

  /// Écrit un document `notifications`, poussé par `onCreateNotification` (déjà déployé). Un échec est
  /// journalisé par core et n'annule rien : la relation est déjà écrite.
  static void _push(_Ctx c, String to, {required String type, required String title, required String body}) =>
      NotifPermissionController.sendNotification([to], title: title, body: body, type: type, metadata: {'uid': c.me});
}
