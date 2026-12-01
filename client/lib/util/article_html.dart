import 'dart:math';

import 'package:flutter/widgets.dart'; // TextSpan + `characters` (réexporté par widgets.dart)
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' show parseFragment;

/// Blancs ASCII seulement : l'espace insécable (`&nbsp;`) de la typographie française est gardé.
final _blanks = RegExp(r'[ \t\n\r\f]+');

/// Corps HTML d'un article → spans plats (texte + style, sans enfants), prêts pour `Text.rich`
/// et pour la coupe du « voir plus ». Deux paragraphes sont séparés par une ligne vide.
/// Balises mises en forme : `p`, `br`, `b`, `strong` ; toute autre balise rend son texte au style
/// courant.
List<TextSpan> articleSpans(String html, {required TextStyle base, required TextStyle strong}) {
  final paragraphs = <List<TextSpan>>[];
  var current = <TextSpan>[];

  void flush() {
    final p = _trimRight(_trimLeft(current));
    if (p.isNotEmpty) paragraphs.add(p);
    current = [];
  }

  void walk(dom.Node node, TextStyle style) {
    if (node is dom.Text) {
      final text = node.data.replaceAll(_blanks, ' ');
      if (text.isNotEmpty) current.add(TextSpan(text: text, style: style));
      return;
    }
    if (node is! dom.Element) return;
    switch (node.localName) {
      case 'p':
        flush();
        for (final c in node.nodes) {
          walk(c, style);
        }
        flush();
      case 'br':
        current.add(TextSpan(text: '\n', style: style));
      default:
        final s = node.localName == 'b' || node.localName == 'strong' ? strong : style;
        for (final c in node.nodes) {
          walk(c, s);
        }
    }
  }

  for (final n in parseFragment(html).nodes) {
    walk(n, base);
  }
  flush();
  return [
    for (final (i, p) in paragraphs.indexed) ...[
      if (i > 0) TextSpan(text: '\n\n', style: base),
      ...p,
    ],
  ];
}

/// Au plus [chars] unités UTF-16 de [spans] (même décompte que les offsets de `TextPainter`),
/// coupées sur une frontière de graphème, blancs de fin retirés pour que le « … voir plus » colle
/// au dernier mot. Couper une paire de substitution (emoji) rendrait l'UTF-16 mal formé : le moteur
/// remplace alors le segment par « � » et signale une FlutterError.
List<TextSpan> truncateSpans(List<TextSpan> spans, int chars) {
  final out = <TextSpan>[];
  var left = chars;
  for (final s in spans) {
    if (left <= 0) break;
    final text = s.text ?? '';
    out.add(text.length <= left ? s : TextSpan(text: _graphemePrefix(text, left), style: s.style));
    left -= text.length;
  }
  return _trimRight(out);
}

/// Plus long préfixe de [text] fait de graphèmes entiers et tenant dans [units] unités UTF-16.
String _graphemePrefix(String text, int units) {
  var length = 0;
  for (final g in text.characters) {
    if (length + g.length > units) break;
    length += g.length;
  }
  return text.substring(0, length);
}

String articlePlainText(String html) => parseFragment(html).text ?? '';

/// ≈ 200 mots par minute, 1 minute au moins.
int estimateReadingMinutes(String html) {
  final words = articlePlainText(html).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  return max(1, (words / 200).ceil());
}

List<TextSpan> _trimLeft(List<TextSpan> spans) {
  final i = spans.indexWhere((s) => (s.text ?? '').trimLeft().isNotEmpty);
  if (i < 0) return const [];
  return [TextSpan(text: spans[i].text!.trimLeft(), style: spans[i].style), ...spans.skip(i + 1)];
}

List<TextSpan> _trimRight(List<TextSpan> spans) {
  final i = spans.lastIndexWhere((s) => (s.text ?? '').trimRight().isNotEmpty);
  if (i < 0) return const [];
  return [...spans.take(i), TextSpan(text: spans[i].text!.trimRight(), style: spans[i].style)];
}
