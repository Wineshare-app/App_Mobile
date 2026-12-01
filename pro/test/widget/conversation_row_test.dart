import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/model/conversation.dart';
import 'package:wineshare_pro/provider/messages_provider.dart';
import 'package:wineshare_pro/routes/app_router.gr.dart';
import 'package:wineshare_pro/view/widget/conversation_row.dart';

import '../support/spy_router.dart';

Future<SpyRouter> _pump(WidgetTester tester, PublicProfile? profile) async {
  final spy = SpyRouter();
  await tester.pumpWidget(ProviderScope(
    overrides: [participantProfileProvider.overrideWith((ref, uid) => Stream.value(profile))],
    child: MaterialApp(
      home: Scaffold(body: withSpyRouter(spy, const ConversationRow(conversation: Conversation(id: 'c1_pro1', otherUid: 'c1')))),
    ),
  ));
  await tester.pump();
  return spy;
}

void main() {
  testWidgets('appui sur l\'avatar : profil du correspondant', (tester) async {
    final spy = await _pump(tester, const PublicProfile(id: 'c1', firstname: 'Margot'));

    await tester.tap(find.byKey(const Key('conversation-avatar')));

    expect(spy.pushed, hasLength(1));
    expect((spy.pushed.single as UserProfileRoute).rawPathParams['uid'], 'c1');
  });

  testWidgets('correspondant supprimé : l\'avatar n\'ouvre rien', (tester) async {
    final spy = await _pump(tester, null);

    await tester.tap(find.byKey(const Key('conversation-avatar')));

    expect(spy.pushed, isEmpty);
  });
}
