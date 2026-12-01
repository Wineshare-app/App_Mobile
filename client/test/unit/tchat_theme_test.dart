import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosmos_chat/kosmos_chat.dart';
import 'package:wineshare/config/tchat_theme.dart';

void main() {
  test('la clé du thème est celle lue en dur par le package', () {
    expect(kTchatMessageThemeKey, 'tchat_message_theme');
  });

  testWidgets('la barre de saisie reprend la maquette', (tester) async {
    final theme = wsTchatMessageTheme();
    expect(theme.actionButtonColor, WsColor.primary);
    expect(theme.emojiIconColor, WsColor.textSecondary);
    expect(theme.inputDecoration!.fillColor, WsColor.actionSheetBg);
    expect((theme.inputDecoration!.enabledBorder as OutlineInputBorder).borderRadius, BorderRadius.circular(25));
    expect(theme.inputContainerDecoration!.color, WsColor.surface);
  });

  testWidgets('seuls les champs de la barre changent', (tester) async {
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

  testWidgets('wsMicIcon : micro de 20 dans une boîte de 40', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Center(child: Consumer(builder: (context, ref, _) => wsMicIcon(context, ref, TchatModel(participants: ['me', 'x'])))),
      ),
    ));
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.getSize(find.byType(SvgPicture)).height, formatHeight(20));
    expect(tester.getSize(find.descendant(of: find.byType(Consumer), matching: find.byType(SizedBox)).first).height, formatHeight(40));
  });
}
