import 'package:commun/commun.dart';
import 'package:core_kosmos/core_kosmos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const member = 'Membre WineShare';
  Map<String, dynamic> name(Map<String, dynamic> u) => chatUserData(u, memberLabel: member);

  test('prénom présent : gardé, pseudo masqué', () {
    final d = name({'firstname': 'Kofi', 'lastname': 'K', 'pseudo': 'kk'});
    expect(d['firstname'], 'Kofi');
    expect(d['pseudo'], isNull);
  });
  test('sans prénom : le nom', () => expect(name({'lastname': 'Kingston'})['firstname'], 'Kingston'));
  test('sans prénom ni nom : le pseudo', () => expect(name({'firstname': '', 'pseudo': 'kk'})['firstname'], 'kk'));
  test('profil vide mais document existant : « Membre WineShare »', () {
    expect(name({'userData': <String, dynamic>{}})['firstname'], member);
    expect(name({'pseudo': '  '})['firstname'], member);
  });
  test('document absent (map vide) : rendu tel quel, le chat affiche « supprimé »', () => expect(name({}), isEmpty));
  test('les autres champs sont conservés', () => expect(name({'userProfileImage': {'url': 'u'}})['userProfileImage'], {'url': 'u'}));

  // kosmos_chat fait SocialUser.fromJson({...data, 'id': ''}) sans garde : une exception y laisse le correspondant absent.
  SocialUser parse(Map<String, dynamic> d) => SocialUser.fromJson({...d, 'id': ''}).copyWith(id: 'u1');

  test('document mal typé : fromJson ne lève pas, le correspondant est dégradé', () {
    final u = parse(name({
      'firstname': 42,
      'lastname': ['x'],
      'phone': 33600000001,
      'email': true,
      'rating': 'bon',
      'profileImage': 7,
      'userProfileImage': 'pas-une-map',
    }));
    expect(u.firstname, member);
    expect(u.userProfileImage, isNull);
  });
  test('image de profil mal formée : url non texte ignorée, url valide gardée', () {
    expect(parse(name({'firstname': 'A', 'userProfileImage': {'url': 3, 'compressedUrl': 'c'}})).userProfileImage?.compressedUrl, 'c');
    expect(parse(name({'firstname': 'A', 'userProfileImage': {'url': 3}})).userProfileImage?.url, isNull);
  });
  test('lecture Firestore en échec : correspondant présent, nommé « Membre WineShare »', () async {
    final d = await chatUserDataSafe(() async => throw StateError('permission-denied'), memberLabel: member);
    expect(d, isNotEmpty);
    expect(parse(d).firstname, member);
  });
  test('chatUserDataSafe rend les données normalisées quand la lecture réussit, et une map vide telle quelle', () async {
    expect((await chatUserDataSafe(() async => {'firstname': 'Kofi'}, memberLabel: member))['firstname'], 'Kofi');
    expect(await chatUserDataSafe(() async => {}, memberLabel: member), isEmpty);
  });
}
