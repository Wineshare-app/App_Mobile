import 'package:flutter/material.dart';
import '../theme/ws_text.dart';

/// Description de post : 2 lignes + « Lire plus… » inline (Figma 477:5284), tap → texte complet.
class WsExpandableText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextStyle? linkStyle;
  final String readMoreLabel;
  final int maxLines;
  /// Appelé quand l'utilisateur tape « Lire plus… » (en plus du dépli interne) — permet à un appelant
  /// qui maintient une copie séparée du même texte (ex. mesure offstage) de synchroniser son propre état.
  final VoidCallback? onExpand;
  const WsExpandableText(this.text, {super.key, this.style, this.linkStyle, required this.readMoreLabel, this.maxLines = 2, this.onExpand});

  @override
  State<WsExpandableText> createState() => _WsExpandableTextState();
}

class _WsExpandableTextState extends State<WsExpandableText> {
  bool _expanded = false;

  @override
  void didUpdateWidget(WsExpandableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) _expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style ?? WsText.postBody;
    final linkStyle = widget.linkStyle ?? WsText.postReadMore;
    if (_expanded) return Text(widget.text, style: style);
    return LayoutBuilder(builder: (context, constraints) {
      final scaler = MediaQuery.textScalerOf(context);
      final link = TextSpan(text: '… ${widget.readMoreLabel}', style: linkStyle);
      final linkPainter = TextPainter(text: link, textDirection: TextDirection.ltr, textScaler: scaler)..layout(maxWidth: constraints.maxWidth);
      final painter = TextPainter(text: TextSpan(text: widget.text, style: style), maxLines: widget.maxLines, textDirection: TextDirection.ltr, textScaler: scaler)
        ..layout(maxWidth: constraints.maxWidth);
      if (!painter.didExceedMaxLines) return Text(widget.text, style: style);
      // Dernier caractère visible sur la dernière ligne, en laissant la place du lien.
      final cut = painter.getPositionForOffset(Offset(constraints.maxWidth - linkPainter.width, painter.height - 1)).offset.clamp(0, widget.text.length);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _expanded = true);
          widget.onExpand?.call();
        },
        child: Text.rich(TextSpan(text: widget.text.substring(0, cut).trimRight(), style: style, children: [link])),
      );
    });
  }
}
