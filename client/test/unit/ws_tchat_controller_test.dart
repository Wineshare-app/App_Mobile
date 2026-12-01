import 'dart:convert';
import 'dart:io';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/controller/ws_tchat_controller.dart';

void main() {
  test('un propriétaire apparaît sous le nom et le logo de sa fiche', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('pro1').set({'firstname': 'Victor', 'lastname': 'D', 'email': 'pro@x.fr'});
    await db.collection('establishments').doc('le-barav').set({'name': 'Le Barav', 'ownerUid': 'pro1', 'logoUrl': 'https://x/logo.jpg'});

    final data = await WsTchatController(db).getUserData('pro1');

    expect(data['firstname'], 'Le Barav');
    expect(data['lastname'], '');
    expect(data['pseudo'], isNull);
    expect(data['userProfileImage'], {'url': 'https://x/logo.jpg'});
    expect(data['email'], 'pro@x.fr');
  });

  test('un client garde ses propres données, sans pseudo pour que le chat affiche son prénom', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('c1').set({'firstname': 'Anna', 'lastname': 'Clark', 'pseudo': 'anna_clark'});

    expect(await WsTchatController(db).getUserData('c1'), {'firstname': 'Anna', 'lastname': 'Clark', 'pseudo': null});
  });

  test('un client sans prénom ni nom s\'affiche sous son pseudo, sinon « Membre WineShare »', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('c2').set({'firstname': '', 'pseudo': 'julie.test'});
    await db.collection('users').doc('c3').set({'phone': '+33600000002'});

    expect((await WsTchatController(db).getUserData('c2'))['firstname'], 'julie.test');
    expect((await WsTchatController(db).getUserData('c3'))['firstname'], 'app.messages.member');
    expect(await WsTchatController(db).getUserData('absent'), isEmpty);
  });

  test('un document mal typé donne un correspondant dégradé que SocialUser.fromJson accepte', () async {
    final db = FakeFirebaseFirestore();
    await db.collection('users').doc('bad').set({'firstname': 12, 'phone': 33600000003, 'profileImage': 5, 'userProfileImage': 'x'});

    final data = await WsTchatController(db).getUserData('bad');

    expect(data['firstname'], 'app.messages.member');
    expect(SocialUser.fromJson({...data, 'id': ''}).userProfileImage, isNull);
  });

  test('la clé « app.messages.member » existe dans fr-FR.json', () {
    final messages = jsonDecode(File('assets/translations/fr-FR.json').readAsStringSync())['app']['messages'];
    expect(messages['member'], 'Membre WineShare');
  });

  test('canMessageOwner : une fiche avec propriétaire, qui n\'est pas moi', () {
    expect(canMessageOwner(null, 'c1'), isFalse);
    expect(canMessageOwner('', 'c1'), isFalse);
    expect(canMessageOwner('pro1', 'pro1'), isFalse);
    expect(canMessageOwner('pro1', null), isTrue);
    expect(canMessageOwner('pro1', 'c1'), isTrue);
  });
}
