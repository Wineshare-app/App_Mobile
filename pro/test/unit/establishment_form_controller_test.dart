import 'dart:convert';
import 'dart:io';

import 'package:commun/commun.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
// ignore: depend_on_referenced_packages
import 'package:fake_firebase_security_rules/fake_firebase_security_rules.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/establishment_form_controller.dart';
import 'package:wineshare_pro/provider/establishment_provider.dart';
import 'package:wineshare_pro/repository/address_locator.dart';
import 'package:wineshare_pro/repository/address_suggester.dart';
import 'package:wineshare_pro/util/opening_hours.dart';

import '../support/fake_address_locator.dart';

/// Le document réel : agrégats non nuls et sous-collection `reviews/*` vivante.
/// C'est exactement ce qu'un `set(toJson())` remettrait à zéro.
Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  await db.collection(FsCollections.establishments).doc('le-barav').set({
    'name': 'Le Barav',
    'ownerUid': 'pro-1',
    'type': 'bar',
    'description': 'Bar à vin nature',
    'address': '6 rue Charles-François Dupuis, Paris 3e',
    'city': 'Paris 3e',
    'tags': ['Tranquille', 'Vins nature'],
    'images': ['https://cdn/old.jpg'],
    'visible': true,
    'partner': true,
    'rating': 4.2,
    'reviewsCount': 87,
    'location': {'lat': 48.86, 'lng': 2.36},
  });
  return db;
}

class _FakeStorage extends MediaStorage {
  final uploaded = <String>[];
  final deleted = <String>[];

  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    uploaded.add(path);
    return 'https://cdn/$path';
  }

  @override
  Future<void> delete(String path) async => deleted.add(path);
}

/// Un `File` qui n'existe pas sur le disque : `_FakeStorage` ne le lit jamais.
File _photo(String name) => File('/tmp/$name');

/// [premium] : le compte est abonné (la règle historique : au moins un tag) ou non (les tags sont facultatifs).
Future<(EstablishmentFormController, EstablishmentRepository, FakeFirebaseFirestore, _FakeStorage)> _open({FakeAddressLocator? locator, bool premium = true}) async {
  final db = await _seed();
  final repo = EstablishmentRepository(db);
  final storage = _FakeStorage();
  final c = EstablishmentFormController(repo: repo, storage: storage, locator: locator ?? FakeAddressLocator(), db: db, isPremium: () => premium);
  c.hydrate(await repo.byOwner('pro-1'));
  return (c, repo, db, storage);
}

void main() {
  test('dirty est faux à l\'ouverture, vrai à la première frappe, faux si la frappe est annulée', () async {
    final (c, _, _, _) = await _open();
    expect(c.state.dirty, isFalse);
    expect(c.state.name, 'Le Barav');

    c.setName('Le Barave');
    expect(c.state.dirty, isTrue);

    // `dirty` est calculé, pas mémorisé : revenir à la valeur chargée éteint la barre.
    c.setName('Le Barav');
    expect(c.state.dirty, isFalse);
  });

  test('validation : les 5 champs à astérisque de p-093, dont au moins un tag', () async {
    final (c, _, _, _) = await _open();
    expect(c.state.isValid(premium: true), isTrue);

    c.setTags([]);
    expect(c.state.isValid(premium: true), isFalse);

    c.setTags(['Terrasse']);
    c.setDescription('   ');
    expect(c.state.isValid(premium: true), isFalse, reason: 'une description d\'espaces ne remplit pas le champ');
  });

  test('validation d\'un non-abonné : les tags sont facultatifs, les 4 autres champs restent obligatoires', () async {
    final (c, _, _, _) = await _open(premium: false);
    c.setTags([]);
    expect(c.state.isValid(premium: false), isTrue, reason: 'il ne peut pas poser de tag : sa fiche ne doit pas rester invalide pour autant');

    c.setDescription('   ');
    expect(c.state.isValid(premium: false), isFalse);
    c.setDescription('Bar à vin nature');
    c.setAddress('');
    expect(c.state.isValid(premium: false), isFalse);
  });

  test('setTags tronque au plafond du catalogue', () async {
    final (c, _, _, _) = await _open();
    c.setTags(kEstablishmentTags.take(kMaxEstablishmentTags + 2).toList());
    expect(c.state.tags.length, kMaxEstablishmentTags);
  });

  test('le diff ne porte QUE les champs modifiés', () async {
    final (c, _, _, _) = await _open();
    expect(c.diff(), isEmpty);

    c.setName('Le Barav Marais');
    // `nameNormalized` suit le nom : il n'est jamais saisi, il en est dérivé.
    expect(c.diff(), {'name': 'Le Barav Marais', 'nameNormalized': normalize('Le Barav Marais')});

    c.setType(kEstTypeCaviste);
    expect(c.diff().keys, containsAll(['name', 'nameNormalized', 'type']));
    // Ni description, ni adresse, ni tags, ni images : ils n'ont pas bougé.
    expect(c.diff().keys, isNot(contains('description')));
    expect(c.diff().keys, isNot(contains('images')));
  });

  test('`visible` est forcé à false dès qu\'un champ obligatoire manque', () async {
    final (c, _, _, _) = await _open();
    c.setTags([]);
    expect(c.diff()['visible'], isFalse);

    // Complet à nouveau : on ne touche plus à la visibilité, ce n'est pas notre champ.
    c.setTags(['Terrasse']);
    expect(c.diff().containsKey('visible'), isFalse);
  });

  test('non-abonné sans tag : `visible` n\'est PAS forcé à false (la fiche ne reste pas invisible à jamais)', () async {
    final db = await _seed();
    await db.collection(FsCollections.establishments).doc('le-barav').update({'visible': false, 'tags': <String>[]});
    final repo = EstablishmentRepository(db);
    final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator(), isPremium: () => false)
      ..hydrate(await repo.byOwner('pro-1'));

    c.setVisible(true);
    expect(c.diff()['visible'], isTrue);
    expect(c.diff().containsKey('tags'), isFalse, reason: 'les tags ne sont pas dans le diff : rien à écrire');
  });

  test('abonné sans tag : `visible` reste forcé à false (règle inchangée)', () async {
    final db = await _seed();
    await db.collection(FsCollections.establishments).doc('le-barav').update({'visible': false, 'tags': <String>[]});
    final repo = EstablishmentRepository(db);
    final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator(), isPremium: () => true)
      ..hydrate(await repo.byOwner('pro-1'));

    c.setVisible(true);
    expect(c.diff().containsKey('visible'), isFalse, reason: 'false attendu, false en base : rien à écrire');
  });

  test('non-abonné : un enregistrement ne touche pas aux tags déjà enregistrés', () async {
    final (c, _, db, _) = await _open(premium: false);
    c.setName('Le Barav Marais');
    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc['tags'], ['Tranquille', 'Vins nature']);
    expect(doc['visible'], isTrue);
  });

  test('contact : e-mail et téléphone sont écrits rognés, laissés tels quels s\'ils ne bougent pas', () async {
    final (c, _, db, _) = await _open();
    expect(c.diff().keys, isNot(contains('contactEmail')));
    expect(c.diff().keys, isNot(contains('contactPhone')));

    c.setContactEmail(' contact@exemple.fr ');
    c.setContactPhone('01 42 00 00 00');
    expect(c.state.dirty, isTrue);
    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc['contactEmail'], 'contact@exemple.fr');
    expect(doc['contactPhone'], '01 42 00 00 00');
    expect(c.diff(), isEmpty);
  });

  test('contact : un e-mail ou un téléphone mal formé bloque l\'enregistrement, un champ vide est permis', () async {
    final (c, _, db, _) = await _open();
    expect(c.state.contactValid, isTrue, reason: 'facultatifs');

    c.setContactEmail('pas-un-mail');
    expect(c.state.contactEmailValid, isFalse);
    expect(await c.save(ownerUid: 'pro-1'), isFalse);
    c.setContactEmail('');
    c.setContactPhone('abc');
    expect(c.state.contactPhoneValid, isFalse);
    expect(await c.save(ownerUid: 'pro-1'), isFalse);

    c.setContactPhone('+33 1 42 00 00 00');
    expect(c.state.contactValid, isTrue);
    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc.containsKey('contactPhone'), isFalse, reason: 'rien n\'a été écrit');
  });

  test('save écrit le diff et laisse partner / rating / reviewsCount intacts', () async {
    final (c, _, db, _) = await _open();
    c.setDescription('Cave voûtée, vins nature');

    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc['description'], 'Cave voûtée, vins nature');
    expect(doc['partner'], isTrue);
    expect(doc['rating'], 4.2);
    expect(doc['reviewsCount'], 87);
    // Adresse inchangée : la position du seed n'est pas touchée.
    expect(doc['location'], {'lat': 48.86, 'lng': 2.36});
    expect(doc['name'], 'Le Barav');

    // Après enregistrement la barre disparaît : l'état chargé est devenu l'état courant.
    expect(c.state.dirty, isFalse);
    expect(c.diff(), isEmpty);
  });

  test('save envoie les photos et le logo puis ajoute des String à images[]', () async {
    final (c, _, db, storage) = await _open();
    c.addPhoto(_photo('a.jpg'));
    c.setLogo(_photo('logo.jpg'));

    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    expect(storage.uploaded, hasLength(2));
    expect(storage.uploaded.last, 'establishments/le-barav/logo.jpg');
    expect(storage.uploaded.first, startsWith('establishments/le-barav/photos/'));

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    // Un élément non-String rendrait le document illisible et le retirerait de `fetchAll`.
    expect(doc['images'], everyElement(isA<String>()));
    expect((doc['images'] as List).first, 'https://cdn/old.jpg');
    expect(doc['logoUrl'], 'https://cdn/establishments/le-barav/logo.jpg');
  });

  test('un nouveau logo devient la photo de profil du compte, et seul ce champ de users bouge', () async {
    final (c, _, db, _) = await _open();
    await db.collection(FsCollections.users).doc('pro-1').set({
      'pseudo': 'Le Barav',
      'email': 'pro@exemple.fr',
      'userProfileImage': {'url': 'https://cdn/ancienne.jpg', 'compressedUrl': 'https://cdn/ancienne-min.jpg'},
    });
    c.setLogo(_photo('logo.jpg'));

    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    expect((await db.collection(FsCollections.users).doc('pro-1').get()).data(), {
      'pseudo': 'Le Barav',
      'email': 'pro@exemple.fr',
      // `compressedUrl` est lu avant `url` : laissé en place, il montrerait l'ancienne photo.
      'userProfileImage': {'url': 'https://cdn/establishments/le-barav/logo.jpg', 'compressedUrl': null},
    });
  });

  test('un enregistrement sans nouveau logo ne touche pas la photo de profil', () async {
    final (c, _, db, _) = await _open();
    const user = {'pseudo': 'Le Barav', 'userProfileImage': {'url': 'https://cdn/perso.jpg'}};
    await db.collection(FsCollections.users).doc('pro-1').set(user);
    c.setDescription('Cave voûtée');

    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    expect((await db.collection(FsCollections.users).doc('pro-1').get()).data(), user);
  });

  group('backfillProfileImage', () {
    test('pose le logo de la fiche sur un compte sans photo, sans toucher au reste', () async {
      final db = FakeFirebaseFirestore();
      await db.collection(FsCollections.users).doc('pro-1').set({'pseudo': 'Le Barav', 'email': 'pro@exemple.fr'});

      await backfillProfileImage(db, uid: 'pro-1', logoUrl: 'https://cdn/logo.jpg');

      expect((await db.collection(FsCollections.users).doc('pro-1').get()).data(), {
        'pseudo': 'Le Barav',
        'email': 'pro@exemple.fr',
        'userProfileImage': {'url': 'https://cdn/logo.jpg', 'compressedUrl': null},
      });
    });

    for (final (label, current) in [
      ('déjà le logo', 'https://cdn/logo.jpg'),
      ('une autre photo, jamais écrasée', 'https://cdn/perso.jpg'),
    ]) {
      test('aucune écriture si la photo est $label', () async {
        final db = FakeFirebaseFirestore();
        await db.collection(FsCollections.users).doc('pro-1').set({'userProfileImage': {'url': current}});
        // Toute écriture après le seed lèverait : c'est la preuve que la garde tient.
        db.securityRules = FakeFirebaseSecurityRules('''
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read: if true;
      allow update: if false;
    }
  }
}''');

        await backfillProfileImage(db, uid: 'pro-1', logoUrl: 'https://cdn/logo.jpg');

        expect((await db.collection(FsCollections.users).doc('pro-1').get()).data(), {'userProfileImage': {'url': current}});
      });
    }

    test('ne fait rien pour une fiche sans logo', () async {
      final db = FakeFirebaseFirestore();
      // Pas de doc `users/pro-1` : un `get` ou un `update` le révélerait en le créant.
      await backfillProfileImage(db, uid: 'pro-1', logoUrl: null);

      expect((await db.collection(FsCollections.users).doc('pro-1').get()).exists, isFalse);
    });
  });

  test('une photo retirée sort de images[] sans toucher aux autres champs', () async {
    final (c, _, db, _) = await _open();
    c.removeImage('https://cdn/old.jpg');
    expect(c.state.dirty, isTrue);

    expect(await c.save(ownerUid: 'pro-1'), isTrue);
    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc['images'], isEmpty);
    expect(doc['rating'], 4.2);
  });

  test('un envoi qui échoue ne touche pas Firestore et purge ce qui était déjà monté', () async {
    final db = await _seed();
    final storage = _FakeStorage();
    // Le logo part APRÈS les photos : le second envoi casse, le premier est déjà en ligne.
    final c = EstablishmentFormController(repo: EstablishmentRepository(db), storage: _ThrowOnSecond(storage), locator: FakeAddressLocator());
    c.hydrate(await EstablishmentRepository(db).byOwner('pro-1'));
    c.setDescription('ne doit pas être écrite');
    c.addPhoto(_photo('a.jpg'));
    c.setLogo(_photo('logo.jpg'));

    expect(await c.save(ownerUid: 'pro-1'), isFalse);
    expect(c.state.error, isNotNull);

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    expect(doc['description'], 'Bar à vin nature', reason: 'aucune écriture Firestore après un envoi cassé');
    expect(storage.deleted, hasLength(1), reason: 'la photo déjà montée est purgée');
    expect(storage.deleted.single, startsWith('establishments/le-barav/photos/'));
  });

  test('un logo de remplacement n\'est jamais purgé : il occupe le chemin de l\'ancien', () async {
    final db = await _seed();
    // Une URL de téléchargement porte un jeton : remplacer le fichier au même chemin en produit
    // une nouvelle, donc le diff porte bien `logoUrl`.
    await db.collection(FsCollections.establishments).doc('le-barav').update({'logoUrl': 'https://cdn/le-barav/logo.jpg?token=ancien'});
    final storage = _FakeStorage();
    // L'envoi passe, c'est l'écriture Firestore qui casse.
    final c = EstablishmentFormController(repo: _FailingRepo(db), storage: storage, locator: FakeAddressLocator());
    c.hydrate(await EstablishmentRepository(db).byOwner('pro-1'));
    c.setLogo(_photo('logo.jpg'));

    expect(await c.save(ownerUid: 'pro-1'), isFalse);
    expect(storage.uploaded, ['establishments/le-barav/logo.jpg']);
    expect(storage.deleted, isEmpty, reason: 'purger ce chemin effacerait aussi le logo que la fiche pointe encore');
  });

  test('sans fiche, save crée le document avec son ownerUid', () async {
    final db = FakeFirebaseFirestore();
    final repo = EstablishmentRepository(db);
    final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator())..hydrate(null);
    c.setType(kEstTypeCaviste);
    c.setName('La Cave d\'Or');
    c.setDescription('Caviste de quartier');
    c.setAddress('3 rue du Vin, Lyon');
    c.setTags(['Vins bio']);

    expect(await c.save(ownerUid: 'pro-2'), isTrue);
    final snap = await db.collection(FsCollections.establishments).get();
    expect(snap.docs, hasLength(1));
    expect(snap.docs.single.data()['ownerUid'], 'pro-2');
    expect(snap.docs.single.data()['nameNormalized'], normalize('La Cave d\'Or'));
    expect(c.state.dirty, isFalse);
  });

  test('sans fiche, l\'établissement part visible (p-105) : le document créé porte visible: true', () async {
    final db = FakeFirebaseFirestore();
    final c = EstablishmentFormController(repo: EstablishmentRepository(db), storage: _FakeStorage(), locator: FakeAddressLocator())..hydrate(null);
    expect(c.state.visible, isTrue);
    c.setType(kEstTypeCaviste);
    c.setName('La Cave d\'Or');
    c.setDescription('Caviste de quartier');
    c.setAddress('3 rue du Vin, Lyon');
    c.setTags(['Vins bio']);

    expect(await c.save(ownerUid: 'pro-2'), isTrue);
    expect((await db.collection(FsCollections.establishments).get()).docs.single.data()['visible'], isTrue);
  });

  test('sans fiche, interrupteur éteint : visible: false est écrit explicitement', () async {
    final db = FakeFirebaseFirestore();
    final c = EstablishmentFormController(repo: EstablishmentRepository(db), storage: _FakeStorage(), locator: FakeAddressLocator())..hydrate(null);
    c.setType(kEstTypeCaviste);
    c.setName('La Cave d\'Or');
    c.setDescription('Caviste de quartier');
    c.setAddress('3 rue du Vin, Lyon');
    c.setTags(['Vins bio']);
    c.setVisible(false);

    expect(await c.save(ownerUid: 'pro-2'), isTrue);
    expect((await db.collection(FsCollections.establishments).get()).docs.single.data()['visible'], isFalse);
  });

  test('une modification de l\'onglet Horaires rend le MÊME formulaire sale (modale p-095)', () async {
    final (c, _, _, _) = await _open();
    // `dirty` est le seul drapeau que lit `confirmLeaveEstablishmentForm` : l'état est partagé
    // entre les deux sous-onglets, la modale se déclenche donc aussi depuis les horaires.
    c.setVisible(false);
    expect(c.state.dirty, isTrue);
    c.setVisible(true);
    expect(c.state.dirty, isFalse, reason: 'revenir à la valeur chargée éteint la barre');

    c.setDay('mon', {'closed': false, 'open': 1080, 'close': 0});
    expect(c.state.dirty, isTrue);
  });

  test('reposer un jour identique ne salit pas le formulaire', () async {
    final db = await _seed();
    await db.collection(FsCollections.establishments).doc('le-barav').update({
      'openingHours': {'mon': {'closed': false, 'open': 1080, 'close': 1440}},
    });
    final repo = EstablishmentRepository(db);
    final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator())..hydrate(await repo.byOwner('pro-1'));

    // La feuille rend TOUJOURS une nouvelle Map : sans comparaison de contenu, rouvrir un jour
    // et valider sans rien changer ferait apparaître la barre « Enregistrer ».
    c.setDay('mon', {'closed': false, 'open': 1080, 'close': 1440});
    expect(c.state.dirty, isFalse);
    expect(c.diff(), isEmpty);
  });

  test('save écrit openingHours sous sa forme canonique (minuit = 1440)', () async {
    final (c, _, db, _) = await _open();
    // Minuit saisi par la feuille : 00:00 == 0 minute.
    c.setDay('mon', {'closed': false, 'open': 1080, 'close': 0});
    c.setDay('sun', {'closed': true});
    c.setVisible(false);

    expect(c.diff()['visible'], isFalse);
    expect(await c.save(ownerUid: 'pro-1'), isTrue);

    final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
    final hours = doc['openingHours'] as Map<String, dynamic>;
    expect(hours.keys, kOpeningHoursDays, reason: 'les 7 jours sont écrits');
    expect(hours['mon'], {'closed': false, 'open': 1080, 'close': 1440}, reason: 'minuit ne redevient jamais 0');
    expect(hours['sun'], {'closed': true});
    expect(doc['visible'], isFalse);
    // Les agrégats survivent à une écriture d'horaires comme à toute autre.
    expect(doc['rating'], 4.2);
    expect(doc['reviewsCount'], 87);
    expect(doc['partner'], isTrue);
  });

  test('une fiche incomplète ne peut pas être rendue visible', () async {
    final db = await _seed();
    await db.collection(FsCollections.establishments).doc('le-barav').update({'visible': false});
    final repo = EstablishmentRepository(db);
    final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator())..hydrate(await repo.byOwner('pro-1'));

    c.setTags([]);
    c.setVisible(true);
    expect(c.diff().containsKey('visible'), isFalse, reason: 'false attendu, false en base : rien à écrire');
  });

  group('géocodage de l\'adresse', () {
    const located = LocatedAddress(lat: 48.8651, lng: 2.3799);
    const seedLocation = {'lat': 48.86, 'lng': 2.36};
    const lyon = LocatedAddress(lat: 45.7578, lng: 4.832, city: 'Lyon 2e', postalCode: '69002', region: 'Auvergne-Rhône-Alpes', department: 'Rhône', country: 'France');
    const townKeys = ['city', 'postalCode', 'region', 'department', 'country'];

    Future<Map<String, dynamic>> doc(FakeFirebaseFirestore db, String id) async =>
        (await db.collection(FsCollections.establishments).doc(id).get()).data()!;

    /// Fiche vierge (pro qui vient de s'inscrire), formulaire valide, écritures espionnées.
    (EstablishmentFormController, _SpyRepo, FakeFirebaseFirestore) fresh(FakeAddressLocator locator, {String address = '  3 rue du Vin, Lyon  '}) {
      final db = FakeFirebaseFirestore();
      final repo = _SpyRepo(db);
      final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: locator)..hydrate(null);
      c.setType(kEstTypeCaviste);
      c.setName('La Cave d\'Or');
      c.setDescription('Caviste de quartier');
      c.setAddress(address);
      c.setTags(['Vins bio']);
      return (c, repo, db);
    }

    /// Fiche existante (le seed a une position), écritures espionnées.
    Future<(EstablishmentFormController, _SpyRepo, FakeFirebaseFirestore)> existing(FakeAddressLocator locator) async {
      final db = await _seed();
      final repo = _SpyRepo(db);
      final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: locator);
      c.hydrate(await repo.byOwner('pro-1'));
      return (c, repo, db);
    }

    test('création : l\'adresse est localisée et la position part dans la création', () async {
      final locator = FakeAddressLocator(result: located);
      final (c, repo, db) = fresh(locator);

      expect(await c.save(ownerUid: 'pro-2'), isTrue);

      expect(locator.calls, ['3 rue du Vin, Lyon'], reason: 'adresse nettoyée, un seul appel');
      expect(repo.creates.single['location'], {'lat': 48.8651, 'lng': 2.3799});
      expect(repo.updates, isEmpty);
      final saved = (await db.collection(FsCollections.establishments).get()).docs.single.data();
      expect(saved['location'], {'lat': 48.8651, 'lng': 2.3799});
      expect(saved.containsKey('lat') || saved.containsKey('lng'), isFalse, reason: 'jamais de lat/lng à plat');
      expect(c.state.addressNotLocated, isFalse);
    });

    test('création : city, postalCode et region partent dans la création, avec address et location', () async {
      final locator = FakeAddressLocator(result: lyon);
      final (c, repo, db) = fresh(locator);

      expect(await c.save(ownerUid: 'pro-2'), isTrue);

      expect(repo.creates.single['city'], 'Lyon 2e');
      expect(repo.creates.single['postalCode'], '69002');
      expect(repo.creates.single['region'], 'Auvergne-Rhône-Alpes');
      expect([repo.creates.single['department'], repo.creates.single['country']], ['Rhône', 'France']);
      expect(repo.creates.single['location'], {'lat': 45.7578, 'lng': 4.832});
      expect(repo.updates, isEmpty, reason: 'une seule écriture');
      final saved = (await db.collection(FsCollections.establishments).get()).docs.single.data();
      expect([saved['city'], saved['postalCode'], saved['region'], saved['department'], saved['country']], ['Lyon 2e', '69002', 'Auvergne-Rhône-Alpes', 'Rhône', 'France']);
    });

    test('adresse modifiée : une seule updateFields porte address, location, city, postalCode, region, department et country', () async {
      final locator = FakeAddressLocator(result: lyon);
      final (c, repo, db) = await existing(locator);
      c.setAddress('Place Bellecour, 69002 Lyon');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(repo.updates, hasLength(1));
      expect(repo.updates.single['address'], 'Place Bellecour, 69002 Lyon');
      expect(repo.updates.single['location'], {'lat': 45.7578, 'lng': 4.832});
      expect(repo.updates.single['city'], 'Lyon 2e');
      expect(repo.updates.single['postalCode'], '69002');
      expect(repo.updates.single['region'], 'Auvergne-Rhône-Alpes');
      expect([repo.updates.single['department'], repo.updates.single['country']], ['Rhône', 'France']);
      final saved = await doc(db, 'le-barav');
      expect([saved['city'], saved['postalCode'], saved['region']], ['Lyon 2e', '69002', 'Auvergne-Rhône-Alpes'], reason: 'plus « Paris 3e »');
      expect(saved['rating'], 4.2, reason: 'les agrégats ne bougent pas');
    });

    test('le géocodeur ne fournit que le code postal : seul lui est écrit, city garde son ancienne valeur', () async {
      final locator = FakeAddressLocator(result: const LocatedAddress(lat: 45.7578, lng: 4.832, postalCode: '69002'));
      final (c, repo, db) = await existing(locator);
      c.setAddress('Place Bellecour, 69002 Lyon');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(repo.updates.single['postalCode'], '69002');
      expect(repo.updates.single.containsKey('city'), isFalse);
      expect(repo.updates.single.containsKey('region'), isFalse);
      expect(repo.updates.single.containsKey('department'), isFalse);
      expect(repo.updates.single.containsKey('country'), isFalse);
      final saved = await doc(db, 'le-barav');
      expect(saved['postalCode'], '69002');
      expect(saved['city'], 'Paris 3e', reason: 'jamais effacée');
      expect(saved.containsKey('region'), isFalse);
    });

    test('chaînes vides : jamais écrites (ni création, ni modification)', () async {
      const blank = LocatedAddress(lat: 45.7578, lng: 4.832, city: '', postalCode: '', region: '', department: '', country: '');
      final (c, repo, db) = await existing(FakeAddressLocator(result: blank));
      c.setAddress('Place Bellecour, 69002 Lyon');
      expect(await c.save(ownerUid: 'pro-1'), isTrue);
      expect(repo.updates.single.keys, ['address', 'location']);
      expect((await doc(db, 'le-barav'))['city'], 'Paris 3e');

      final (c2, repo2, _) = fresh(FakeAddressLocator(result: blank));
      expect(await c2.save(ownerUid: 'pro-2'), isTrue);
      expect(repo2.creates.single.keys.where(townKeys.contains), isEmpty);
    });

    test('création puis photo : la position part avec la création, jamais avec la seconde écriture', () async {
      final locator = FakeAddressLocator(result: located);
      final (c, repo, _) = fresh(locator);
      c.addPhoto(_photo('a.jpg'));

      expect(await c.save(ownerUid: 'pro-2'), isTrue);

      expect(repo.creates.single['location'], {'lat': 48.8651, 'lng': 2.3799});
      expect(repo.updates.single.containsKey('location'), isFalse);
      expect(repo.updates.single.keys, ['images']);
      expect(locator.calls, hasLength(1));
    });

    test('adresse modifiée : une seule updateFields, qui porte l\'adresse ET la position', () async {
      final locator = FakeAddressLocator(result: located);
      final (c, repo, db) = await existing(locator);
      c.setAddress('12 rue Oberkampf, Paris 11e');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, ['12 rue Oberkampf, Paris 11e']);
      expect(repo.updates, hasLength(1));
      expect(repo.updates.single['address'], '12 rue Oberkampf, Paris 11e');
      expect(repo.updates.single['location'], {'lat': 48.8651, 'lng': 2.3799});
      final saved = await doc(db, 'le-barav');
      expect(saved['location'], {'lat': 48.8651, 'lng': 2.3799});
      expect(saved['rating'], 4.2, reason: 'les agrégats ne bougent pas');
      expect(c.state.addressNotLocated, isFalse);
    });

    test('adresse inchangée : aucun appel au localisateur, aucun champ location, city, postalCode ni region', () async {
      final locator = FakeAddressLocator(result: lyon);
      final (c, repo, db) = await existing(locator);
      c.setDescription('Cave voûtée');
      // Même adresse, retapée avec des espaces : ce n'est pas une modification.
      c.setAddress('  6 rue Charles-François Dupuis, Paris 3e ');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, isEmpty);
      expect(repo.updates.single.keys, ['description']);
      expect((await doc(db, 'le-barav'))['location'], seedLocation);
      expect((await doc(db, 'le-barav'))['city'], 'Paris 3e');
      expect(c.state.addressNotLocated, isFalse);
    });

    test('échec (null) : la fiche est enregistrée sans location, city, postalCode ni region ; l\'existant est conservé, le signal est levé', () async {
      final locator = FakeAddressLocator(result: null);
      final (c, repo, db) = await existing(locator);
      c.setAddress('Quelque part introuvable');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, hasLength(1));
      expect(repo.updates.single['address'], 'Quelque part introuvable');
      expect(repo.updates.single.containsKey('location'), isFalse);
      expect(repo.updates.single.keys.where(townKeys.contains), isEmpty);
      final saved = await doc(db, 'le-barav');
      expect(saved['address'], 'Quelque part introuvable');
      expect(saved['location'], seedLocation, reason: 'jamais effacée');
      expect(saved['city'], 'Paris 3e', reason: 'périmée mais jamais effacée');
      expect(c.state.addressNotLocated, isTrue);
      expect(c.state.error, isNull);
      expect(c.state.dirty, isFalse);

      // Même adresse au prochain enregistrement : pas de nouvel essai, et le signal retombe.
      c.setDescription('Cave voûtée');
      expect(await c.save(ownerUid: 'pro-1'), isTrue);
      expect(locator.calls, hasLength(1));
      expect(c.state.addressNotLocated, isFalse);
    });

    test('échec à la création : la fiche est créée sans location, le signal est levé', () async {
      final locator = FakeAddressLocator(result: null);
      final (c, repo, db) = fresh(locator);

      expect(await c.save(ownerUid: 'pro-2'), isTrue);

      expect(repo.creates.single.containsKey('location'), isFalse);
      expect(repo.creates.single.keys.where(townKeys.contains), isEmpty);
      expect((await db.collection(FsCollections.establishments).get()).docs.single.data().containsKey('location'), isFalse);
      expect(c.state.addressNotLocated, isTrue);
    });

    test('adresse blanche : aucun appel, aucune location, pas de signal', () async {
      final locator = FakeAddressLocator(result: located);
      final (c, repo, _) = await existing(locator);
      c.setAddress('   ');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, isEmpty);
      expect(repo.updates.single.containsKey('location'), isFalse);
      expect(c.state.addressNotLocated, isFalse);
    });

    for (final (label, lat, lng) in [
      ('latitude > 90', 91.0, 2.0),
      ('latitude < -90', -90.5, 2.0),
      ('longitude > 180', 48.0, 180.1),
      ('longitude < -180', 48.0, -181.0),
      ('latitude NaN', double.nan, 2.0),
      ('longitude infinie', 48.0, double.infinity),
    ]) {
      test('$label : traitée comme un échec, jamais écrite', () async {
        final locator = FakeAddressLocator(result: LocatedAddress(lat: lat, lng: lng, city: 'Lyon 2e', postalCode: '69002', region: 'Auvergne-Rhône-Alpes'));
        final (c, repo, db) = await existing(locator);
        c.setAddress('12 rue Oberkampf, Paris 11e');

        expect(await c.save(ownerUid: 'pro-1'), isTrue);

        expect(repo.updates.single.containsKey('location'), isFalse);
        expect(repo.updates.single.keys.where(townKeys.contains), isEmpty, reason: 'sans position valide, la commune non plus');
        expect((await doc(db, 'le-barav'))['location'], seedLocation);
        expect(c.state.addressNotLocated, isTrue);
      });
    }

    test('le message « adresse non localisée » est traduit (l\'onglet l\'affiche après l\'enregistrement)', () {
      final fr = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync()) as Map<String, dynamic>;
      final save = ((fr['app'] as Map<String, dynamic>)['establishment'] as Map<String, dynamic>)['save'] as Map<String, dynamic>;
      expect(save['geocode-failed'], isA<String>());
      expect((save['geocode-failed'] as String).trim(), isNotEmpty);
    });

    test('diff reste synchrone et pur : il ne localise rien et ne porte pas de location', () async {
      final locator = FakeAddressLocator(result: located);
      final (c, _, _) = await existing(locator);
      c.setAddress('12 rue Oberkampf, Paris 11e');

      expect(c.diff(), {'address': '12 rue Oberkampf, Paris 11e'});
      expect(locator.calls, isEmpty);
    });
  });

  group('suggestion d\'adresse choisie', () {
    const bellecour = AddressSuggestion(
      label: '1 Place Bellecour 69002 Lyon',
      located: LocatedAddress(lat: 45.7578, lng: 4.832, city: 'Lyon 2e', postalCode: '69002', region: 'Auvergne-Rhône-Alpes', department: 'Rhône', country: 'France'),
    );
    const guessed = LocatedAddress(lat: 10.0, lng: 20.0, city: 'Devinée');

    (EstablishmentFormController, _SpyRepo, FakeFirebaseFirestore) fresh(FakeAddressLocator locator) {
      final db = FakeFirebaseFirestore();
      final repo = _SpyRepo(db);
      final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: locator)..hydrate(null);
      c.setType(kEstTypeCaviste);
      c.setName('La Cave d\'Or');
      c.setDescription('Caviste de quartier');
      c.setTags(['Vins bio']);
      return (c, repo, db);
    }

    Future<(EstablishmentFormController, _SpyRepo, FakeFirebaseFirestore)> existing(FakeAddressLocator locator) async {
      final db = await _seed();
      final repo = _SpyRepo(db);
      final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: locator);
      c.hydrate(await repo.byOwner('pro-1'));
      return (c, repo, db);
    }

    test('choisir une suggestion écrit son libellé dans le champ et rend le formulaire modifié', () async {
      final (c, _, _) = await existing(FakeAddressLocator());
      expect(c.state.dirty, isFalse);

      c.selectSuggestion(bellecour);

      expect(c.state.address, '1 Place Bellecour 69002 Lyon');
      expect(c.state.dirty, isTrue);
    });

    test('création : la position, la commune, le code postal et la région de la suggestion partent sans appeler le géocodeur', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, db) = fresh(locator);
      c.selectSuggestion(bellecour);

      expect(await c.save(ownerUid: 'pro-2'), isTrue);

      expect(locator.calls, isEmpty, reason: 'l\'adresse choisie est exacte : rien à deviner');
      expect(repo.creates.single['address'], '1 Place Bellecour 69002 Lyon');
      expect(repo.creates.single['location'], {'lat': 45.7578, 'lng': 4.832});
      expect([repo.creates.single['city'], repo.creates.single['postalCode'], repo.creates.single['region']], ['Lyon 2e', '69002', 'Auvergne-Rhône-Alpes']);
      expect([repo.creates.single['department'], repo.creates.single['country']], ['Rhône', 'France']);
      expect(repo.updates, isEmpty, reason: 'une seule écriture');
      final saved = (await db.collection(FsCollections.establishments).get()).docs.single.data();
      expect(saved['location'], {'lat': 45.7578, 'lng': 4.832});
      expect(c.state.addressNotLocated, isFalse);
    });

    test('adresse existante : une seule updateFields porte l\'adresse choisie et tout ce qu\'elle localise', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, db) = await existing(locator);
      c.selectSuggestion(bellecour);

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, isEmpty);
      expect(repo.updates, hasLength(1));
      expect(repo.updates.single['address'], '1 Place Bellecour 69002 Lyon');
      expect(repo.updates.single['location'], {'lat': 45.7578, 'lng': 4.832});
      final saved = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
      expect([saved['city'], saved['postalCode'], saved['region']], ['Lyon 2e', '69002', 'Auvergne-Rhône-Alpes']);
    });

    test('modifier le texte après le choix l\'annule : l\'enregistrement retombe sur le géocodage du texte', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, _) = await existing(locator);
      c.selectSuggestion(bellecour);
      c.setAddress('1 Place Bellecour 69002 Lyon, bâtiment B');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, ['1 Place Bellecour 69002 Lyon, bâtiment B']);
      expect(repo.updates.single['location'], {'lat': 10.0, 'lng': 20.0}, reason: 'la position du texte modifié, pas celle de la suggestion');
      expect(repo.updates.single['city'], 'Devinée');
    });

    test('retaper exactement le libellé choisi redonne sa valeur au choix', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, _) = await existing(locator);
      c.selectSuggestion(bellecour);
      c.setAddress('autre chose');
      c.setAddress('  1 Place Bellecour 69002 Lyon ');

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, isEmpty);
      expect(repo.updates.single['location'], {'lat': 45.7578, 'lng': 4.832});
    });

    test('une suggestion à la position hors bornes n\'est jamais écrite : repli sur le géocodage du texte', () async {
      for (final bad in [double.nan, double.infinity, 95.0]) {
        final locator = FakeAddressLocator(result: guessed);
        final (c, repo, _) = await existing(locator);
        c.selectSuggestion(AddressSuggestion(label: 'Adresse piégée 69002 Lyon', located: LocatedAddress(lat: bad, lng: 4.8)));

        expect(await c.save(ownerUid: 'pro-1'), isTrue, reason: 'latitude : $bad');

        expect(locator.calls, ['Adresse piégée 69002 Lyon'], reason: 'latitude : $bad');
        expect(repo.updates.single['location'], {'lat': 10.0, 'lng': 20.0}, reason: 'latitude : $bad');
      }
    });

    test('après l\'enregistrement le choix est oublié : une retouche ultérieure est géocodée', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, _) = await existing(locator);
      c.selectSuggestion(bellecour);
      await c.save(ownerUid: 'pro-1');
      expect(c.state.picked, isNull);

      c.setAddress('12 rue Oberkampf, Paris 11e');
      c.setAddress('1 Place Bellecour 69002 Lyon');
      c.setAddress('1 Place Bellecour 69002 Lyon, cour intérieure');
      await c.save(ownerUid: 'pro-1');

      expect(locator.calls, ['1 Place Bellecour 69002 Lyon, cour intérieure']);
      expect(repo.updates.last['location'], {'lat': 10.0, 'lng': 20.0});
    });

    test('abandonner la saisie (reset) oublie aussi le choix', () async {
      final (c, _, _) = await existing(FakeAddressLocator());
      c.selectSuggestion(bellecour);

      c.reset();

      expect(c.state.picked, isNull);
      expect(c.state.address, '6 rue Charles-François Dupuis, Paris 3e');
    });

    test('un libellé choisi qui est déjà l\'adresse enregistrée ne relocalise rien', () async {
      final locator = FakeAddressLocator(result: guessed);
      final (c, repo, _) = await existing(locator);
      c.selectSuggestion(const AddressSuggestion(label: '6 rue Charles-François Dupuis, Paris 3e', located: LocatedAddress(lat: 48.86518, lng: 2.3632)));

      expect(await c.save(ownerUid: 'pro-1'), isTrue);

      expect(locator.calls, isEmpty);
      expect(repo.updates.where((u) => u.containsKey('location')), isEmpty, reason: 'adresse inchangée : la position d\'origine reste');
    });
  });

  group('galerie : une seule photo pour un non-abonné', () {
    /// La fiche du Barav avec [images] comme galerie en base.
    Future<(EstablishmentFormController, EstablishmentRepository, FakeFirebaseFirestore, _FakeStorage)> open(List<String> images, {required bool premium}) async {
      final db = await _seed();
      await db.collection(FsCollections.establishments).doc('le-barav').update({'images': images});
      final repo = EstablishmentRepository(db);
      final storage = _FakeStorage();
      final c = EstablishmentFormController(repo: repo, storage: storage, locator: FakeAddressLocator(), db: db, isPremium: () => premium)
        ..hydrate(await repo.byOwner('pro-1'));
      return (c, repo, db, storage);
    }

    test('sans photo : la première passe, la deuxième est refusée', () async {
      final (c, _, _, _) = await open([], premium: false);
      expect(c.canAddPhoto, isTrue);

      c.addPhoto(_photo('a.jpg'));
      expect(c.state.newPhotos.map((f) => f.path), ['/tmp/a.jpg']);
      expect(c.canAddPhoto, isFalse);

      c.addPhoto(_photo('b.jpg'));
      expect(c.state.newPhotos.map((f) => f.path), ['/tmp/a.jpg'], reason: 'une seule photo dans la galerie');
    });

    test('déjà une photo en ligne : aucune autre ne s\'ajoute, le brouillon reste propre', () async {
      final (c, _, _, _) = await open(['https://cdn/old.jpg'], premium: false);
      expect(c.canAddPhoto, isFalse);

      c.addPhoto(_photo('a.jpg'));
      expect(c.state.newPhotos, isEmpty);
      expect(c.state.dirty, isFalse);
    });

    test('les photos déjà présentes sont conservées, et restent retirables', () async {
      final (c, _, db, _) = await open(['https://cdn/1.jpg', 'https://cdn/2.jpg', 'https://cdn/3.jpg'], premium: false);
      expect(c.state.images, hasLength(3), reason: 'rien n\'est retiré d\'office');
      expect(c.diff(), isEmpty);

      c.removeImage('https://cdn/2.jpg');
      expect(c.state.images, ['https://cdn/1.jpg', 'https://cdn/3.jpg']);
      expect(await c.save(ownerUid: 'pro-1'), isTrue);
      final doc = (await db.collection(FsCollections.establishments).doc('le-barav').get()).data()!;
      expect(doc['images'], ['https://cdn/1.jpg', 'https://cdn/3.jpg']);
    });

    test('abonné : aucune limite', () async {
      final (c, _, _, _) = await open(['https://cdn/old.jpg'], premium: true);
      for (final n in ['a', 'b', 'c']) {
        expect(c.canAddPhoto, isTrue);
        c.addPhoto(_photo('$n.jpg'));
      }
      expect(c.state.newPhotos, hasLength(3));
    });

    test('l\'abonnement est relu à chaque ajout : il peut changer pendant la saisie', () async {
      var premium = false;
      final db = await _seed();
      await db.collection(FsCollections.establishments).doc('le-barav').update({'images': <String>[]});
      final repo = EstablishmentRepository(db);
      final c = EstablishmentFormController(repo: repo, storage: _FakeStorage(), locator: FakeAddressLocator(), isPremium: () => premium)
        ..hydrate(await repo.byOwner('pro-1'));

      c.addPhoto(_photo('a.jpg'));
      c.addPhoto(_photo('b.jpg'));
      expect(c.state.newPhotos, hasLength(1));

      premium = true;
      c.addPhoto(_photo('b.jpg'));
      expect(c.state.newPhotos, hasLength(2));
    });
  });

  test('reset revient aux valeurs chargées (abandon confirmé sur p-095)', () async {
    final (c, _, _, _) = await _open();
    c.setName('brouillon');
    c.addPhoto(_photo('a.jpg'));
    c.setVisible(false);
    c.reset();
    expect(c.state.name, 'Le Barav');
    expect(c.state.newPhotos, isEmpty);
    expect(c.state.visible, isTrue);
    expect(c.state.dirty, isFalse);
  });
}

/// Laisse passer le premier envoi et casse le second (la photo monte, le logo échoue).
class _ThrowOnSecond extends MediaStorage {
  final _FakeStorage inner;
  int _n = 0;
  _ThrowOnSecond(this.inner);

  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    if (_n++ > 0) throw StateError('upload');
    return inner.upload(path: path, file: file, contentType: contentType);
  }

  @override
  Future<void> delete(String path) => inner.delete(path);
}

/// Garde la trace de chaque écriture de fiche : `creates` / `updates` = les champs reçus, dans l'ordre.
class _SpyRepo extends EstablishmentRepository {
  _SpyRepo(super.db);

  final creates = <Map<String, dynamic>>[];
  final updates = <Map<String, dynamic>>[];

  @override
  Future<String> create(Map<String, dynamic> fields, {required String ownerUid}) {
    creates.add(fields);
    return super.create(fields, ownerUid: ownerUid);
  }

  @override
  Future<void> updateFields(String id, Map<String, dynamic> fields) {
    updates.add(fields);
    return super.updateFields(id, fields);
  }
}

/// Les envois passent, `updateFields` casse : la branche de purge s'exécute avec le document
/// intact en base. (`FakeFirebaseFirestore.update` ne lève pas sur un document absent, il faut
/// donc injecter l'échec ici.)
class _FailingRepo extends EstablishmentRepository {
  _FailingRepo(super.db);

  @override
  Future<void> updateFields(String id, Map<String, dynamic> fields) => Future.error(StateError('write'));
}
