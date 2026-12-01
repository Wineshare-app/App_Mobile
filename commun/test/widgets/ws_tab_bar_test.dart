import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:iconsax/iconsax.dart';

/// Glyphe d'icône de la barre (rendu en texte, cf. `WsTabBar._icon`).
Finder glyph(IconData i) => find.text(String.fromCharCode(i.codePoint));

const _items = [
  WsTabItem(label: 'Accueil', icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
  WsTabItem(label: 'Blog', icon: WsGlyphs.documentText, activeIcon: WsGlyphs.documentFilled),
];

Widget _host(int index, ValueChanged<int> onTap) => ProviderScope(
      child: MaterialApp(home: Scaffold(bottomNavigationBar: WsTabBar(index: index, onTap: onTap, items: _items))),
    );

void main() {
  testWidgets("l'item actif porte l'icône pleine, les autres le trait", (tester) async {
    await tester.pumpWidget(_host(0, (_) {}));
    expect(glyph(WsGlyphs.homeFilled), findsOneWidget);
    expect(glyph(WsGlyphs.documentText), findsOneWidget);
    expect(glyph(WsGlyphs.documentFilled), findsNothing);
  });

  testWidgets("libellé sur deux lignes : icône alignée sur les autres, texte centré (« Évènements & promos » du pro)", (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const items = [
      WsTabItem(label: 'Établissement', icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
      WsTabItem(label: 'Évènements & promos', icon: WsGlyphs.calendar, activeIcon: WsGlyphs.calendarFilled),
      WsTabItem(label: 'Carte', icon: WsGlyphs.glass, activeIcon: WsGlyphs.glassFilled),
      WsTabItem(label: 'Messages', icon: WsGlyphs.message, activeIcon: WsGlyphs.messageFilled),
      WsTabItem(label: 'Paramètres', icon: WsGlyphs.setting, activeIcon: Iconsax.setting_25),
    ];
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: Scaffold(bottomNavigationBar: WsTabBar(index: 1, onTap: (_) {}, items: items))),
    ));

    final long = tester.renderObject<RenderParagraph>(find.text('Évènements & promos'));
    expect(long.size.height, greaterThan(tester.renderObject<RenderParagraph>(find.text('Carte')).size.height), reason: 'le libellé doit bien passer sur deux lignes');
    expect(tester.getCenter(glyph(WsGlyphs.calendarFilled)).dy, tester.getCenter(glyph(WsGlyphs.home)).dy);
    expect(tester.getTopLeft(find.text('Évènements & promos')).dy, tester.getTopLeft(find.text('Carte')).dy);
    expect(long.textAlign, TextAlign.center);
    expect(tester.takeException(), isNull);
  });

  testWidgets("libellé d'un seul mot trop large (« Établissement ») : réduit pour rester dans sa case, texte agrandi compris", (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const items = [
      WsTabItem(label: 'Établissement', icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
      WsTabItem(label: 'Carte', icon: WsGlyphs.glass, activeIcon: WsGlyphs.glassFilled),
      WsTabItem(label: 'Messages', icon: WsGlyphs.message, activeIcon: WsGlyphs.messageFilled),
      WsTabItem(label: 'Réglages', icon: WsGlyphs.setting, activeIcon: Iconsax.setting_25),
      WsTabItem(label: 'Profil', icon: WsGlyphs.user, activeIcon: WsGlyphs.user),
    ];
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.3)), child: child!),
        home: Scaffold(bottomNavigationBar: WsTabBar(index: 0, onTap: (_) {}, items: items)),
      ),
    ));
    final cell = tester.getRect(find.ancestor(of: find.text('Établissement'), matching: find.byType(Expanded)).first);
    // Le Text est contraint à sa case : on mesure les glyphes réellement posés, pas sa boîte.
    final p = tester.renderObject<RenderParagraph>(find.text('Établissement'));
    expect(p.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 13)), hasLength(1), reason: 'un mot seul ne se coupe pas en deux lignes');
    for (final b in p.getBoxesForSelection(const TextSelection(baseOffset: 0, extentOffset: 13))) {
      expect(p.localToGlobal(b.toRect().topLeft).dx, greaterThanOrEqualTo(cell.left - 0.5));
      expect(p.localToGlobal(b.toRect().bottomRight).dx, lessThanOrEqualTo(cell.right + 0.5));
    }
  });

  testWidgets("taper un item remonte son index", (tester) async {
    int? tapped;
    await tester.pumpWidget(_host(0, (i) => tapped = i));
    await tester.tap(find.text('Blog'));
    expect(tapped, 1);
  });

  testWidgets("glyphe dans une boîte carrée centrée sur l'onglet, aligné à gauche (marques combinantes d'Iconsax, loupe Explorer)", (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const items = [
      WsTabItem(label: 'Accueil', icon: WsGlyphs.home, activeIcon: WsGlyphs.homeFilled),
      WsTabItem(label: 'Explorer', icon: WsGlyphs.search, activeIcon: WsGlyphs.searchFilled), // U+05AA, marque combinante
    ];
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(home: Scaffold(bottomNavigationBar: WsTabBar(index: 1, onTap: (_) {}, items: items))),
    ));
    // La police réelle n'est pas chargée en test : on vérifie la géométrie qui rend l'avance nulle inoffensive.
    final box = find.ancestor(of: glyph(WsGlyphs.searchFilled), matching: find.byType(SizedBox)).first;
    final cell = tester.getRect(find.ancestor(of: box, matching: find.byType(Expanded)).first);
    expect(tester.getCenter(box).dx, closeTo(cell.center.dx, 0.01));
    expect(tester.getTopLeft(glyph(WsGlyphs.searchFilled)).dx, closeTo(tester.getTopLeft(box).dx, 0.01));
    expect(tester.takeException(), isNull);
  });
}
