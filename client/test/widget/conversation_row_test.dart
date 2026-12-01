import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/model/conversation.dart';
import 'package:wineshare/provider/messages_provider.dart';
import 'package:wineshare/routes/app_router.gr.dart';
import 'package:wineshare/view/widget/conversation_row.dart';

/// Routeur espion : retient les routes poussées (le reste de l'API n'est pas utilisé par le test).
class _SpyRouter implements StackRouter {
  final pushed = <PageRouteInfo>[];
  @override
  StackRouter get root => this;
  @override
  Future<T?> push<T extends Object?>(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    pushed.add(route);
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_SpyRouter> _pump(WidgetTester tester, PublicProfile? peer) async {
  final spy = _SpyRouter();
  await tester.pumpWidget(StackRouterScope(
    controller: spy,
    stateHash: 0,
    child: ProviderScope(
      overrides: [chatPeerProvider('j').overrideWith((ref) async => peer)],
      child: const MaterialApp(home: Scaffold(body: ConversationRow(conversation: Conversation(id: 't1', otherUid: 'j')))),
    ),
  ));
  await tester.pump();
  await tester.pump();
  return spy;
}

void main() {
  testWidgets('avatar : ouvre le profil du correspondant, une seule route', (tester) async {
    final spy = await _pump(tester, const PublicProfile(id: 'j', firstname: 'Jean'));
    await tester.tap(find.byKey(const Key('conversation-avatar')));
    await tester.pump();
    expect(spy.pushed, hasLength(1));
    expect(spy.pushed.single, isA<UserProfileRoute>());
    expect((spy.pushed.single.args as UserProfileRouteArgs).uid, 'j');
  });

  testWidgets('correspondant supprimé : l\'avatar ne pousse rien', (tester) async {
    final spy = await _pump(tester, null);
    await tester.tap(find.byKey(const Key('conversation-avatar')));
    await tester.pump();
    expect(spy.pushed, isEmpty);
  });
}
