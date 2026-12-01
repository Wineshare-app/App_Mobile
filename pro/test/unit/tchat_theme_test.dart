import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare_pro/config/tchat_theme.dart';

void main() {
  test('la clé du thème est celle lue en dur par le paquet', () {
    expect(kTchatMessageThemeKey, 'tchat_message_theme');
  });

  testWidgets('la barre reprend les valeurs de la maquette', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final t = wsTchatMessageTheme();
    expect(t.actionButtonColor, WsColor.primary);
    expect(t.emojiIconColor, WsColor.textSecondary);
    expect(t.inputDecoration!.fillColor, WsColor.actionSheetBg);
    expect((t.inputDecoration!.enabledBorder as OutlineInputBorder).borderRadius, BorderRadius.circular(25));
    expect(t.inputContainerDecoration!.color, WsColor.surface);
  });

  testWidgets('rien d\'autre ne change par rapport au thème du paquet', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final d = kDefaultTchatMessageTheme;
    final restored = wsTchatMessageTheme().copyWith(
      inputContainerDecoration: d.inputContainerDecoration,
      inputDecoration: d.inputDecoration,
      inputTextStyle: d.inputTextStyle,
      emojiIconColor: d.emojiIconColor,
      actionButtonColor: d.actionButtonColor,
    );
    expect(restored, d);
  });

  testWidgets('le micro fait 20 de haut dans une zone de 40', (tester) async {
    const tchat = TchatModel(participants: ['me', 'x']);
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Consumer(builder: (c, ref, _) => Scaffold(body: Center(child: wsMicIcon(c, ref, tchat)))),
      ),
    ));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(SvgPicture)).height, formatHeight(20));
    expect(tester.getSize(find.ancestor(of: find.byType(SvgPicture), matching: find.byType(SizedBox)).first).height, formatHeight(40));
  });
}
