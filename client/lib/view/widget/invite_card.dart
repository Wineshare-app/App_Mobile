import 'dart:io';
import 'dart:ui' as ui;

import 'package:commun/commun.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wineshare/consts/app_consts.dart';

/// La carte est dessinée en 360 × 450 et exportée en 1080 × 1350 (format 4:5 des messageries et des réseaux).
const double kInvitePixelRatio = 3;
const Size _cardSize = Size(360, 450);
const _logo = 'assets/images/splash_logo.png';

const _green = Color(0xFF476525), _greenDark = Color(0xFF2F4518), _cream = Color(0xFFF7F2E8);
const _gold = Color(0xFFE9C25A), _ink = Color(0xFF02132B), _muted = Color(0xFF5B6675);

/// Texte joint à l'image : une image ne se clique pas, le lien doit être dans le message.
String inviteMessage(String code, {String? custom}) {
  final text = custom != null && custom.isNotEmpty
      ? custom
      : code.isEmpty
          ? 'app.invite.message'.tr()
          : 'app.invite.message-code'.tr(namedArgs: {'code': code});
  return text.contains(kShareBaseUrl) ? text : '$text $kShareBaseUrl';
}

/// Aperçu de la carte d'invitation puis partage de l'image et de son message.
Future<void> showInviteSheet(BuildContext context, {required String code, String? message}) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => _InviteSheet(code: code, message: message),
    );

class _InviteSheet extends StatefulWidget {
  final String code;
  final String? message;
  const _InviteSheet({required this.code, this.message});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  final _card = GlobalKey(), _button = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      await precacheImage(const AssetImage(_logo), context);
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: kInvitePixelRatio);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final file = File('${(await getTemporaryDirectory()).path}/wineshare-invitation.png');
      await file.writeAsBytes(png!.buffer.asUint8List());
      // iPad : la feuille de partage s'ancre sur le bouton.
      final box = _button.currentContext!.findRenderObject()! as RenderBox;
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text: inviteMessage(widget.code, custom: widget.message),
        sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
      ));
    } catch (e, st) {
      debugPrint('invitation non partagée: $e\n$st');
      EasyLoading.showError('app.feed.action-failed'.tr());
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: FittedBox(
                child: ClipRRect(borderRadius: BorderRadius.circular(20), child: RepaintBoundary(key: _card, child: InviteCard(code: widget.code))),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              key: _button,
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: _sharing ? null : _share,
                style: FilledButton.styleFrom(backgroundColor: _green, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                icon: const Icon(WsGlyphs.exportArrow, size: 20),
                label: Text('app.invite.share'.tr(), style: const TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
          ]),
        ),
      );
}

TextStyle _style(double size, {FontWeight weight = FontWeight.w400, Color color = _ink, double? height, double spacing = 0}) => TextStyle(
    fontFamily: 'Poppins', fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: spacing, decoration: TextDecoration.none);

/// La carte « Rejoins-moi sur WineShare », aux couleurs de la marque. Tailles fixes : l'image exportée ne dépend ni
/// de l'écran ni de la taille de texte du téléphone.
class InviteCard extends StatelessWidget {
  final String code;
  const InviteCard({super.key, required this.code});

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: SizedBox.fromSize(
          size: _cardSize,
          child: ColoredBox(
            color: _cream,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: _top()),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
                child: Column(children: [
                  if (code.isNotEmpty) ...[_ticket(), const SizedBox(height: 16)],
                  _download(),
                  const SizedBox(height: 12),
                  Text('app.invite.warning'.tr(), textAlign: TextAlign.center, style: _style(7, color: _muted)),
                ]),
              ),
            ]),
          ),
        ),
      );

  Widget _top() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [_green, _greenDark]),
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // Le « WS » de la marque en grand filigrane, coupé par le bord.
          Positioned(right: -56, top: -10, child: Image.asset(_logo, width: 230, color: Colors.white.withValues(alpha: .07))),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 18),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Image.asset(_logo, height: 34, color: _cream),
                const SizedBox(width: 10),
                Text('app.invite.kicker'.tr(), style: _style(8.5, weight: FontWeight.w600, color: _gold, spacing: 2)),
              ]),
              const Spacer(),
              Text.rich(TextSpan(style: _style(34, weight: FontWeight.w700, color: _cream, height: 1.12), children: [
                TextSpan(text: '${'app.invite.title'.tr()}\n'),
                TextSpan(text: 'WineShare', style: _style(40, weight: FontWeight.w700, color: _gold, height: 1.12)),
              ])),
              const SizedBox(height: 10),
              Text('app.invite.subtitle'.tr(), style: _style(11, color: _cream.withValues(alpha: .85), height: 1.5)),
            ]),
          ),
        ]),
      );

  Widget _ticket() => CustomPaint(
        foregroundPainter: _DashedBorder(),
        child: Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('app.invite.code-label'.tr(), style: _style(8.5, weight: FontWeight.w600, color: _green, spacing: .6)),
                Text('app.invite.code-hint'.tr(), style: _style(9.5, color: _muted)),
              ]),
            ),
            const SizedBox(width: 8),
            Text(code, style: _style(25, weight: FontWeight.w700, color: _green, spacing: 4)),
          ]),
        ),
      );

  Widget _download() => Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('app.invite.download'.tr(), style: _style(13, weight: FontWeight.w600)),
            Text('app.invite.platforms'.tr(), style: _style(9.5, color: _muted)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(20)),
          child: Text(Uri.parse(kShareBaseUrl).host.replaceFirst('www.', ''), style: _style(11, weight: FontWeight.w600, color: Colors.white)),
        ),
      ]);
}

/// Pointillés du coupon de parrainage.
class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(14)));
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8) {
        canvas.drawPath(metric.extractPath(d, d + 4.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorder oldDelegate) => false;
}
