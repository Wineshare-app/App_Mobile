import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const margaux = WineModel(id: 'm', name: 'Château Margaux Millésime 2018', establishmentIds: ['le-barav']);
const emilion = WineModel(id: 'e', name: 'Saint-Émilion Grand Cru 2020', establishmentIds: ['la-cave-d-or']);
const rotshield = WineModel(id: 'r', name: 'Jordan Rotshield');
const chablis = WineModel(id: 'c', name: 'Chablis 2022');

void main() {
  test('fetchAll lit la collection', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('wines').doc('m').set({'name': 'Château Margaux Millésime 2018'});
    expect((await WineRepository(db).fetchAll()).single.name, 'Château Margaux Millésime 2018');
  });

  test('suggest : préfixe insensible casse/accents, priorité à l\'établissement, max', () {
    final repo = WineRepository(FakeFirebaseFirestore());
    expect(repo.suggest([margaux, emilion, chablis], 'cha').map((w) => w.id), ['m', 'c']);
    expect(repo.suggest([margaux, emilion, chablis], 'CHA', establishmentId: 'la-cave-d-or').map((w) => w.id), ['m', 'c']);
    expect(repo.suggest([chablis, margaux], 'cha', establishmentId: 'le-barav').first.id, 'm');
    expect(repo.suggest([margaux, emilion, chablis], 'saint-e').single.id, 'e');
    expect(repo.suggest([margaux, chablis], 'cha', max: 1).length, 1);
    expect(repo.suggest([margaux], ''), isEmpty);
  });

  test('suggest : un mot qui n\'est pas en tête du nom est trouvé, les débuts de nom d\'abord', () {
    final repo = WineRepository(FakeFirebaseFirestore());
    expect(repo.suggest([rotshield], 'rotshield').single.id, 'r');
    expect(repo.suggest([emilion], 'emilion').single.id, 'e');
    expect(repo.suggest([rotshield], 'jordan rot').single.id, 'r');
    expect(repo.suggest([rotshield], 'ordan'), isEmpty);
    const roth = WineModel(id: 'x', name: 'Rotshield Réserve');
    expect(repo.suggest([rotshield, roth], 'rot').map((w) => w.id), ['x', 'r']);
  });
}
