import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Les textes des modales p-069 / p-070 (Figma 477:9768 / 477:9800) : recomposés comme le fait `showRewardDialog`,
/// ils doivent redonner mot pour mot la maquette.
void main() {
  final rewards = (jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map)['app']['rewards'] as Map;
  String title(String kind, int n) => '${rewards[kind]['lead']}${(rewards[kind]['accent'] as String).replaceAll('{n}', '$n')}${rewards['tail']}';

  test('p-069 : photo dans 10 établissements', () {
    expect(title('establishments', 10), 'Félicitations, vous avez pris une photo dans 10 établissements !');
  });

  test('p-070 : 25 verres de vin', () {
    expect(title('glasses', 25), 'Félicitations, vous avez consommé 25 verres de vin !');
  });

  test('libellés fixes de la maquette', () {
    expect(rewards['intro'], 'Vous remportez');
    expect(rewards['points'], 'points VIP');
    expect(rewards['balance'], 'Votre solde');
    expect(rewards['ok'], 'Super !');
    expect((rewards['balance-value'] as String).replaceAll('{from}', '320').replaceAll('{to}', '370'), '320 pts → 370 pts');
  });
}
