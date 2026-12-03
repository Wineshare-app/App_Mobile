import 'package:flutter/material.dart';
import 'package:flutter_widget_from_html/flutter_widget_from_html.dart';

/// Texte légal (CGU, confidentialité, mentions) saisi dans `app_config/metadata` : défilant, avec sa barre de
/// défilement. Prend la hauteur de son contenu, au plus celle que laisse le parent.
///
/// [content] est du HTML, ou du texte collé tel quel : sans aucune balise, ses retours à la ligne sont conservés.
class LegalText extends StatefulWidget {
  final String content;
  final TextStyle? textStyle;
  final EdgeInsetsGeometry? padding;

  /// Ce qui suit le texte et défile avec lui (case à cocher, bouton).
  final List<Widget> footer;

  const LegalText(this.content,
      {super.key, this.textStyle, this.padding, this.footer = const []});

  static final _tag = RegExp(r'</?[a-zA-Z][^>]*>');

  static String toHtml(String content) => _tag.hasMatch(content)
      ? content
      : content
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;')
          .replaceAll(RegExp(r'\r\n?|\n'), '<br>');

  @override
  State<LegalText> createState() => _LegalTextState();
}

class _LegalTextState extends State<LegalText> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = HtmlWidget(LegalText.toHtml(widget.content),
        textStyle: widget.textStyle);
    return Scrollbar(
      controller: _controller,
      child: SingleChildScrollView(
        controller: _controller,
        physics: const ClampingScrollPhysics(),
        padding: widget.padding,
        child: widget.footer.isEmpty
            ? text
            : Column(children: [text, ...widget.footer]),
      ),
    );
  }
}
