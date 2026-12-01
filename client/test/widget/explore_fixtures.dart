import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/localization.dart';
// ignore: implementation_imports
import 'package:easy_localization/src/translations.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:wineshare/provider/events_provider.dart';
import 'package:wineshare/provider/explore_provider.dart';
import 'package:wineshare/provider/feed_provider.dart';

/// Fin de la promotion active : un 1er du mois (« 1er juillet ») de l'an prochain, pour vérifier le
/// libellé de validité avec et sans l'année.
final DateTime kActivePromoEnd = DateTime(DateTime.now().year + 1, 7, 1, 20);

/// Traductions réelles : les tests vérifient les textes rendus, pas les clés.
void loadFrenchTranslations() => Localization.load(
      const Locale('fr', 'FR'),
      translations: Translations(jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>),
    );

/// Données d'Explorer lues comme en production, sur une base factice : établissements visibles,
/// carte des vins par groupe de collections, catalogue avec `searchCount`, promotions datées.
Future<void> seedExplore(FakeFirebaseFirestore db) async {
  final est = db.collection(FsCollections.establishments);
  await est.doc('le-barav').set({
    'name': 'Le Barav', 'type': 'bar', 'city': 'Paris 3e', 'location': {'lat': 48.8656, 'lng': 2.3644},
    'tags': ['Tranquille', 'Petite restauration'], 'partner': true, 'rating': 4.2, 'reviewsCount': 87, 'visible': true,
    'images': ['https://example.test/barav.jpg'],
  });
  await est.doc('la-cave-d-or').set({
    'name': "La Cave d'Or", 'type': 'caviste', 'city': 'Paris 11e', 'location': {'lat': 48.8649, 'lng': 2.3703},
    'tags': ['Dégustation'], 'partner': false, 'rating': 5, 'reviewsCount': 12, 'visible': true,
  });
  await est.doc('prive').set({'name': 'Fiche privée', 'type': 'bar', 'visible': false});

  Future<void> entry(String estId, String wineId, Map<String, dynamic> d) =>
      est.doc(estId).collection('wineList').doc(wineId).set({'wineId': wineId, 'rank': 0, ...d});
  await entry('le-barav', 'margaux', {'name': 'Château Margaux Millésime 2018', 'bottlePrice': 12, 'image': 'https://example.test/m.jpg'});
  await entry('la-cave-d-or', 'margaux', {'name': 'Château Margaux Millésime 2018', 'bottlePrice': 14});
  await entry('la-cave-d-or', 'saint-emilion', {'name': 'Saint-Émilion Grand Cru 2020', 'glassPrice': 11, 'rank': 1});
  await entry('prive', 'margaux', {'name': 'Château Margaux Millésime 2018', 'bottlePrice': 99});

  final wines = db.collection(FsCollections.wines);
  await wines.doc('margaux').set({'name': 'Château Margaux Millésime 2018', 'region': 'Bordeaux, France', 'appellation': 'Margaux AOC', 'searchCount': 3});
  await wines.doc('saint-emilion').set({'name': 'Saint-Émilion Grand Cru 2020', 'region': 'Bordeaux, France'});

  final now = DateTime.now();
  final promos = db.collection(FsCollections.promotions);
  // Créée par le pro : ni `city` ni `establishmentName`, la jointure les retrouve.
  await promos.doc('active').set({
    'title': '-30% sur les vins nature', 'badge': '-30%', 'establishmentId': 'le-barav',
    'validUntil': Timestamp.fromDate(kActivePromoEnd),
  });
  await promos.doc('expiree').set({
    'title': 'Finie', 'establishmentId': 'le-barav', 'validUntil': Timestamp.fromDate(now.subtract(const Duration(days: 2))),
  });
  await promos.doc('privee').set({'title': 'Cachée', 'establishmentId': 'prive'});
}

/// [n] vins « Cuvée NN » de plus, tous à la carte du Barav (passé Premium : sans cela la carte est
/// plafonnée à 5 vins par lieu), pour dépasser la taille d'une page d'Explorer.
Future<void> seedManyWines(FakeFirebaseFirestore db, int n) async {
  final barav = db.collection(FsCollections.establishments).doc('le-barav');
  await barav.update({'premium': true});
  for (var i = 0; i < n; i++) {
    final id = 'cuvee-$i';
    final name = 'Cuvée ${i.toString().padLeft(2, '0')}';
    await barav.collection('wineList').doc(id).set({'wineId': id, 'rank': 10 + i, 'name': name, 'bottlePrice': 10});
    await db.collection(FsCollections.wines).doc(id).set({'name': name, 'region': 'Loire, France'});
  }
}

List<Override> exploreOverrides(FakeFirebaseFirestore db) => [
      establishmentRepositoryProvider.overrideWithValue(EstablishmentRepository(db)),
      eventRepositoryProvider.overrideWithValue(EventRepository(db)),
      postRepositoryProvider.overrideWithValue(PostRepository(db)),
      exploreReaderProvider.overrideWithValue(ExploreReader(db)),
      explorePositionProvider.overrideWith((ref) async => null),
      exploreCityProvider.overrideWith((ref) async => null),
    ];

/// Une dégustation récente au Barav (carrousel de la découverte).
Future<void> seedTasting(FakeFirebaseFirestore db) => db.collection(FsCollections.posts).doc('post-1').set({
      'authorId': 'anna', 'author': {'id': 'anna', 'firstname': 'Anna'},
      'establishmentId': 'le-barav', 'establishment': {'id': 'le-barav', 'name': 'Le Barav', 'city': 'Paris 3e'},
      'rating': 4, 'description': 'Très belle dégustation', 'status': 'published',
      'media': [{'type': 'photo', 'url': 'https://example.test/p.jpg'}],
      'createdAt': Timestamp.now(),
    });
