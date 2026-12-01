import 'package:commun/commun.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/view/shell/app_shell_page.dart';

void main() {
  test('barre du bas : Accueil, Évènements, Carte, Explorer, Profil (plus de Messages)', () {
    expect(AppShellPage.items.map((i) => i.label), ['app.tabs.home', 'app.tabs.events', 'app.tabs.map', 'app.tabs.explore', 'app.tabs.profile']);
  });

  test('les chemins d\'onglets suivent le même ordre ; « profile » est pris par les Paramètres (app/profile)', () {
    expect(AppShellPage.tabPaths, ['home', 'events', 'map', 'explore', 'my-profile']);
    expect(AppShellPage.tabPaths.length, AppShellPage.items.length);
  });

  test('onglet Profil : personne en contour inactive, pleine active', () {
    final profile = AppShellPage.items.last;
    expect(profile.icon, WsGlyphs.profile);
    expect(profile.activeIcon, WsGlyphs.profileFilled);
  });

  testWidgets('la barre affiche les cinq libellés dans l\'ordre, de gauche à droite', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Scaffold(bottomNavigationBar: WsTabBar(index: 4, onTap: (_) {}, items: AppShellPage.items))));
    final xs = [for (final l in ['home', 'events', 'map', 'explore', 'profile']) tester.getCenter(find.text('app.tabs.$l')).dx];
    expect(xs, [...xs]..sort());
    expect(find.text('app.tabs.messages'), findsNothing);
  });
}
