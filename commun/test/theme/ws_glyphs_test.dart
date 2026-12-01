import 'dart:io';

import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

/// La classe générée, la police et les sources SVG vont ensemble (tool/ws_icons/README.md).
void main() {
  test('WsGlyphs : une icône par source SVG, codes distincts, police du paquet', () {
    final sources = Directory('tool/ws_icons/svg').listSync().map((f) => f.uri.pathSegments.last).where((n) => n.endsWith('.svg')).map((n) => n.substring(0, n.length - 4)).toSet();
    expect(WsGlyphs.values.keys.toSet(), sources);
    expect(WsGlyphs.values.values.map((i) => i.codePoint).toSet(), hasLength(WsGlyphs.values.length));
    for (final icon in WsGlyphs.values.values) {
      expect(icon.fontFamily, 'WsIcons');
      expect(icon.fontPackage, 'commun');
    }
    expect(File('assets/fonts/WsIcons.ttf').existsSync(), isTrue);
  });
}
