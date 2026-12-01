import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/wine_csv.dart';

const _h = 'Intitulé;Prix au verre;Prix bouteille;Région;Pays;Appellation';

WineCsvResult _p(String s) => parseWineCsv(utf8.encode(s));

/// Le texte tel qu'Excel Windows l'enregistre : un octet par caractère (Windows-1252).
List<int> _win(String s) => [for (final c in s.runes) c == 0x20AC ? 0x80 : c == 0x153 ? 0x9C : c == 0x2019 ? 0x92 : c];

void main() {
  group('séparateurs et syntaxe', () {
    test('point-virgule, virgule et tabulation', () {
      for (final sep in [';', ',', '\t']) {
        final r = _p('Intitulé$sep Prix au verre${sep}Prix bouteille${sep}Région\nMargaux${sep}12$sep${sep}Bordeaux');
        expect(r.failure, isNull, reason: 'sep "$sep"');
        expect(r.wines.single.name, 'Margaux');
        expect(r.wines.single.glassPrice, '12');
        expect(r.wines.single.region, 'Bordeaux');
      }
    });

    test('guillemets, guillemets doublés, séparateur dans un champ', () {
      final r = _p('$_h\n"Le ""Grand"" Vin; rouge";12;;"Bordeaux";FR;"AOC; Margaux"');
      expect(r.wines.single.name, 'Le "Grand" Vin; rouge');
      expect(r.wines.single.appellation, 'AOC; Margaux');
    });

    test('saut de ligne dans un champ : les numéros de ligne suivent', () {
      final r = _p('$_h\n"Vin\nsur deux lignes";12;;Bordeaux\n;;;Loire');
      expect(r.wines.single.name, 'Vin\nsur deux lignes');
      expect(r.issues, [(4, WineCsvIssue.name)]);
    });

    test('fins de ligne CR, LF et CRLF', () {
      final r = _p('$_h\r\nA;1;;X\rB;2;;Y\nC;3;;Z\r\n');
      expect(r.wines.map((w) => w.name), ['A', 'B', 'C']);
    });

    test('lignes vides ignorées, numéros physiques conservés', () {
      final r = _p('$_h\n\n;;;;;\nA;;;Bordeaux\n');
      expect(r.issues, [(4, WineCsvIssue.prices)]);
      expect(r.wines, isEmpty);
    });
  });

  group('décodage', () {
    test('BOM UTF-8 retiré', () {
      final r = parseWineCsv([0xEF, 0xBB, 0xBF, ...utf8.encode('$_h\nA;1;;X')]);
      expect(r.failure, isNull);
      expect(r.wines.single.name, 'A');
    });

    test('latin1 (Excel) quand UTF-8 est invalide', () {
      final r = parseWineCsv(latin1.encode('$_h\nChâteau Léoville;12;;Médoc'));
      expect(r.wines.single.name, 'Château Léoville');
      expect(r.wines.single.region, 'Médoc');
    });
  });

  group('robustesse', () {
    test('Windows-1252 : « € » en 0x80 dans un prix', () {
      final r = parseWineCsv(_win('$_h\nA;12,50 €;;X'));
      expect(r.failure, isNull);
      expect(r.issues, isEmpty);
      expect(r.wines.single.glass, 12.5);
    });

    test('Windows-1252 : « œ » (0x9C) et « ’ » (0x92) dans un intitulé', () {
      final r = parseWineCsv(_win('$_h\nCœur de Côte d’Or;1;;X'));
      expect(r.wines.single.name, 'Cœur de Côte d’Or');
    });

    test('Windows-1252 : les 32 octets 0x80-0x9F ont chacun un caractère', () {
      final r = parseWineCsv([...latin1.encode('$_h\nA'), for (var b = 0x80; b <= 0x9F; b++) b, ...latin1.encode('B;1;;X')]);
      final name = r.wines.single.name;
      expect(name.length, 34);
      expect(name[1], '€');
      expect(name[29], 'œ');
      expect(name[32], 'Ÿ');
    });

    test('ligne plus longue que l\'en-tête (« 6,50 » sans guillemets) : motif columns, aucun vin', () {
      final r = _p('Intitulé,Prix au verre,Prix bouteille,Région,Pays,Appellation\nChablis,6,50,32,00,Bourgogne,France,Chablis');
      expect(r.issues, [(2, WineCsvIssue.columns)]);
      expect(r.wines, isEmpty);
    });

    test('séparateurs en trop (champs vides) : la ligne reste valide', () {
      final r = _p('$_h\nA;1;;X;;;;;');
      expect(r.issues, isEmpty);
      expect(r.wines.single.name, 'A');
    });

    test('guillemet au milieu d\'un champ : ordinaire, les lignes suivantes sont lues', () {
      final r = _p('$_h\nVin 75cl 3";10;;Bordeaux\nA;1;;X\nB;2;;Y');
      expect(r.issues, isEmpty);
      expect(r.wines.map((w) => w.name), ['Vin 75cl 3"', 'A', 'B']);
    });

    test('espace avant le guillemet ouvrant : le champ entre guillemets est gardé entier', () {
      final r = _p('Intitulé,Région,Prix au verre\nChablis, "Bourgogne, France", 12');
      expect(r.wines.single.region, 'Bourgogne, France');
      expect(r.wines.single.glassPrice, '12');
    });

    test('longueur : 200 caractères passent, 201 sont refusés (intitulé, région, appellation)', () {
      final ok = 'a' * kWineCsvMaxText, long = 'a' * (kWineCsvMaxText + 1);
      final r = _p('$_h\n$ok;1;;X\n$long;1;;X\nA;1;;$long\nA;1;;X;;$long');
      expect(r.wines.map((w) => w.name), [ok]);
      expect(r.issues, [(3, WineCsvIssue.length), (4, WineCsvIssue.length), (5, WineCsvIssue.length)]);
    });

    test('longueur : la région compte le pays inconnu ajouté', () {
      final r = _p('$_h\nA;1;;${'a' * 195};Géorgie');
      expect(r.issues, [(2, WineCsvIssue.length)]);
    });

    test('ordre des motifs : columns avant length avant name', () {
      final long = 'a' * (kWineCsvMaxText + 1);
      final r = _p('$_h\n;1;;X;;;extra\n$long;;;');
      expect(r.issues, [(2, WineCsvIssue.columns), (3, WineCsvIssue.length)]);
    });

    test('prix NaN, Infinity, 1e999 : motif price', () {
      final r = _p('$_h\nA;NaN;;X\nB;;Infinity;X\nC;1e999;;X');
      expect(r.issues, [(2, WineCsvIssue.price), (3, WineCsvIssue.price), (4, WineCsvIssue.price)]);
    });
  });

  group('en-tête', () {
    test('ordre libre, casse, accents, colonnes inconnues ignorées', () {
      final r = _p('REGION;intitule;Couleur;PRIX BOUTEILLE\nBordeaux;Margaux;rouge;60');
      expect(r.failure, isNull);
      expect(r.wines.single.name, 'Margaux');
      expect(r.wines.single.bottlePrice, '60');
      expect(r.wines.single.glassPrice, '');
    });

    test('colonnes manquantes citées', () {
      final r = _p('Intitulé;Prix bouteille\nA;1');
      expect(r.failure, WineCsvFailure.missingColumns);
      expect(r.missingColumns, ['Région']);
      expect(r.canImport, isFalse);
    });

    test('aucune colonne de prix : les deux citées', () {
      final r = _p('Intitulé;Région\nA;B');
      expect(r.missingColumns, ['Prix au verre', 'Prix bouteille']);
    });
  });

  group('valeurs', () {
    test('nettoyage des prix', () {
      final r = _p('$_h\nA;12,50 €;1 200 €;X');
      expect(r.wines.single.glassPrice, '12,50');
      expect(r.wines.single.bottlePrice, '1200');
      expect(r.wines.single.glass, 12.5);
    });

    test('pays : défaut, code, nom, Autre, inconnu', () {
      WineCsvResult c(String pays) => _p('$_h\nA;1;;Toscane;$pays');
      expect(c('').wines.single.country, 'FR');
      expect(c('it').wines.single.country, 'IT');
      expect(c('États-Unis').wines.single.country, 'US');
      expect(c('etats unis').wines.single.country, 'US');
      expect(c('Autre').wines.single.country, '');
      final u = c('Géorgie').wines.single;
      expect(u.country, '');
      expect(u.region, 'Toscane, Géorgie');
    });
  });

  group('motifs', () {
    test('un motif par ligne en défaut, le premier trouvé', () {
      final r = _p('$_h\n;1;;X\nA;1;;\nA;;;X\nA;abc;;X\nA;0;;X\nA;1;;X');
      expect(r.issues, [
        (2, WineCsvIssue.name),
        (3, WineCsvIssue.region),
        (4, WineCsvIssue.prices),
        (5, WineCsvIssue.price),
        (6, WineCsvIssue.price),
      ]);
      expect(r.wines.length, 1);
      expect(r.canImport, isFalse);
    });

    test('fichier valide : importable, ordre conservé', () {
      final r = _p('$_h\nA;1;;X\nB;;2;Y');
      expect(r.canImport, isTrue);
      expect(r.wines.map((w) => w.name), ['A', 'B']);
    });
  });

  group('refus', () {
    test('vide, blanc, null, trop gros', () {
      expect(parseWineCsv([]).failure, WineCsvFailure.empty);
      expect(_p(' \n\n ').failure, WineCsvFailure.empty);
      expect(parseWineCsv(null).failure, WineCsvFailure.tooLarge);
      expect(parseWineCsv(List.filled(kWineCsvMaxBytes + 1, 65)).failure, WineCsvFailure.tooLarge);
    });

    test('plafond de lignes et aucune ligne', () {
      String rows(int n) => List.generate(n, (i) => 'V$i;1;;X').join('\n');
      expect(_p('$_h\n${rows(kWineCsvMaxRows)}').failure, isNull);
      expect(_p('$_h\n${rows(kWineCsvMaxRows + 1)}').failure, WineCsvFailure.tooManyRows);
      expect(_p(_h).failure, WineCsvFailure.noRows);
      expect(_p('$_h\n;;;;;').failure, WineCsvFailure.noRows);
    });
  });

  group('fichier modèle', () {
    final file = File('assets/templates/modele-carte-des-vins.csv');

    test('BOM, en-tête exact, noRows sans colonne manquante', () {
      final bytes = file.readAsBytesSync();
      expect(bytes.take(3), [0xEF, 0xBB, 0xBF]);
      expect(utf8.decode(bytes.sublist(3)), '${kWineCsvHeaders.join(';')}\r\n');
      final r = parseWineCsv(bytes);
      expect(r.failure, WineCsvFailure.noRows);
      expect(r.missingColumns, isEmpty);
    });

    test('déclaré dans pubspec.yaml', () {
      expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/templates/'));
    });
  });
}
