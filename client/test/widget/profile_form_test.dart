import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:ui_kosmos_v4/ui_kosmos_v4.dart';
import 'package:wineshare/view/widget/profile_form.dart';

const _labels = ProfileFormLabels(
    firstname: 'Prénom',
    lastname: 'Nom',
    pseudo: 'Pseudonyme',
    birthdate: 'Date de naissance',
    city: 'Ville',
    bio: 'Bio',
    ageError: 'Vous devez avoir 18 ans ou plus pour utiliser WineShare.',
    pseudoError: 'Pseudo : 3 à 20 caractères, lettres, chiffres, « . » ou « _ ».');

Widget _host(ProfileForm form) => ProviderScope(child: MaterialApp(home: Scaffold(body: SingleChildScrollView(child: form))));

void main() {
  testWidgets('valid devient true quand prénom, nom, date ≥ 18 ans et ville sont renseignés', (tester) async {
    bool? valid;
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: '', lastname: '', pseudo: 'anna_wine', birthdate: DateTime(2000, 1, 1)),
      labels: _labels,
      onChanged: (_, v) => valid = v,
    )));
    expect(valid, isNot(true));
    await tester.enterText(find.byKey(const Key('profile_firstname')), 'Anna');
    await tester.enterText(find.byKey(const Key('profile_lastname')), 'Clark');
    await tester.enterText(find.byKey(const Key('profile_city')), 'Paris, France');
    await tester.pump();
    expect(valid, isTrue);
  });

  testWidgets('pseudo obligatoire : sans pseudo le formulaire reste invalide, sans message d\'erreur', (tester) async {
    bool? valid;
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: 'Anna', lastname: 'Clark', city: 'Paris', birthdate: DateTime(2000, 1, 1)),
      labels: _labels,
      onChanged: (_, v) => valid = v,
    )));
    await tester.pump();
    expect(valid, isFalse);
    expect(find.text(_labels.pseudoError), findsNothing);
    await tester.enterText(find.byKey(const Key('profile_pseudo')), 'anna');
    await tester.pump();
    expect(valid, isTrue);
  });

  testWidgets('date < 18 ans → message d\'erreur et invalid', (tester) async {
    bool? valid;
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: 'Anna', lastname: 'Clark', pseudo: 'anna', city: 'Paris', birthdate: DateTime.now().subtract(const Duration(days: 365 * 10))),
      labels: _labels,
      onChanged: (_, v) => valid = v,
    )));
    await tester.pump();
    expect(find.text('Vous devez avoir 18 ans ou plus pour utiliser WineShare.'), findsOneWidget);
    expect(valid, isFalse);
  });

  testWidgets('toucher la photo elle-même (et pas seulement la pastille) ouvre le choix d\'image', (tester) async {
    var picked = 0;
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: '', lastname: ''),
      labels: _labels,
      onPickAvatar: () => picked++,
      onChanged: (_, _) {},
    )));
    await tester.tap(find.byType(CircleAvatar));
    expect(picked, 1);
  });

  testWidgets('majuscule automatique : mots (prénom, nom, ville), phrases (bio), rien pour le pseudo', (tester) async {
    await tester.pumpWidget(_host(ProfileForm(initial: ProfileFormData(firstname: '', lastname: ''), labels: _labels, onChanged: (_, _) {})));
    TextCapitalization cap(Finder f) => tester.widget<TextField>(find.descendant(of: f, matching: find.byType(TextField))).textCapitalization;
    expect(cap(find.byKey(const Key('profile_firstname'))), TextCapitalization.words);
    expect(cap(find.byKey(const Key('profile_lastname'))), TextCapitalization.words);
    expect(cap(find.byKey(const Key('profile_city'))), TextCapitalization.words);
    expect(cap(find.byType(FormTextAreaField)), TextCapitalization.sentences);
  });

  testWidgets('pseudo : espaces et caractères interdits filtrés à la saisie, pseudo trop court ou invalide', (tester) async {
    ProfileFormData? data;
    bool? valid;
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: 'Anna', lastname: 'Clark', city: 'Paris', birthdate: DateTime(2000, 1, 1)),
      labels: _labels,
      onChanged: (d, v) {
        data = d;
        valid = v;
      },
    )));
    await tester.enterText(find.byKey(const Key('profile_pseudo')), 'Top ca@!');
    await tester.pump();
    expect(data!.pseudo, 'Topca');
    expect(valid, isTrue);
    await tester.enterText(find.byKey(const Key('profile_pseudo')), 'ab');
    await tester.pump();
    expect(valid, isFalse);
    expect(find.text(_labels.pseudoError), findsOneWidget);
  });

  testWidgets('pseudo déjà pris : le message de l\'appelant s\'affiche sous le champ', (tester) async {
    await tester.pumpWidget(_host(ProfileForm(
      initial: ProfileFormData(firstname: 'Anna', lastname: 'Clark', pseudo: 'anna'),
      labels: _labels,
      externalPseudoError: 'Ce pseudo est déjà pris.',
      onChanged: (_, _) {},
    )));
    expect(find.text('Ce pseudo est déjà pris.'), findsOneWidget);
  });
}
