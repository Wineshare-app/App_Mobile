import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

void main() {
  testWidgets('style profil : actif vert 12, inactif 50 %', (t) async {
    var idx = 0;
    await t.pumpWidget(ProviderScope(child: MaterialApp(home: Scaffold(body: StatefulBuilder(builder: (c, set) =>
        WsSectionTabs(labels: const ['Publications', 'Dégustations', 'Badges'], index: idx, onChanged: (i) => set(() => idx = i), style: WsSectionTabsStyle.profile))))));
    expect(t.widget<Text>(find.text('Publications')).style!.color, WsColor.primaryFeed);
    expect(t.widget<Text>(find.text('Badges')).style!.color, WsColor.tabInactive);
    await t.tap(find.text('Badges'));
    await t.pump();
    expect(idx, 2);
    expect(t.widget<Text>(find.text('Badges')).style!.color, WsColor.primaryFeed);
  });
}
