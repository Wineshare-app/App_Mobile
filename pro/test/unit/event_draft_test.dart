import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/event_draft.dart';

final _now = DateTime(2026, 9, 23, 10);

EventDraft _complete({bool isEdit = false, int registered = 0}) => EventDraft(
      title: 'Soirée Bordeaux',
      category: EventCategory.soiree,
      startAt: DateTime(2026, 10, 3, 19),
      endAt: DateTime(2026, 10, 3, 22),
      capacity: '30',
      paidOnSite: false,
      isEdit: isEdit,
      registeredCount: registered,
    );

void main() {
  test('brouillon vide : incomplet, aucune erreur affichée', () {
    const d = EventDraft();
    expect(d.isComplete, isFalse);
    expect(d.errors(_now), isEmpty);
    expect(d.canSubmit(_now), isFalse);
  });

  test('brouillon complet et cohérent : publiable', () {
    expect(_complete().canSubmit(_now), isTrue);
  });

  test('titre blanc ou catégorie manquante : incomplet', () {
    expect(_complete().copyWith(title: '   ').isComplete, isFalse);
    expect(const EventDraft(title: 'x', capacity: '3').isComplete, isFalse);
  });

  test('début passé : refusé à la création, accepté en modification', () {
    final past = _complete().copyWith(startAt: DateTime(2026, 9, 1, 19), endAt: DateTime(2026, 9, 1, 22));
    expect(past.errors(_now)[EventField.startAt], 'app.events.form.errors.start-past');
    final pastEdit = _complete(isEdit: true).copyWith(startAt: DateTime(2026, 9, 1, 19), endAt: DateTime(2026, 9, 1, 22));
    expect(pastEdit.errors(_now), isEmpty);
  });

  test('fin avant ou égale au début', () {
    final d = _complete().copyWith(endAt: DateTime(2026, 10, 3, 19));
    expect(d.errors(_now)[EventField.endAt], 'app.events.form.errors.end-before');
  });

  test('places : au moins 1, et jamais sous les inscrits', () {
    expect(_complete().copyWith(capacity: '0').errors(_now)[EventField.capacity], 'app.events.form.errors.capacity');
    expect(_complete(isEdit: true, registered: 12).copyWith(capacity: '10').errors(_now)[EventField.capacity],
        'app.events.form.errors.capacity-below');
    expect(_complete(isEdit: true, registered: 12).copyWith(capacity: '12').errors(_now), isEmpty);
  });

  test('toFields : liste blanche seulement, image émise seulement si connue', () {
    final f = _complete().toFields();
    expect(f.keys.toSet(), {'title', 'description', 'category', 'startAt', 'endAt', 'capacity', 'paidOnSite', 'onSitePrice'});
    expect(f['category'], 'soiree');
    expect(f['capacity'], 30);
    expect(_complete().toFields(imageUrl: 'https://x')['image'], 'https://x');
  });

  test('fromEvent : préremplit, catégorie inconnue → non choisie, sameAs détecte les modifications', () {
    final e = EventModel(id: 'e1', title: 'Atelier', category: EventCategory.unknown, capacity: 12, registeredCount: 4,
        startAt: DateTime(2026, 10, 3, 19), endAt: DateTime(2026, 10, 3, 22), image: 'https://img');
    final d = EventDraft.fromEvent(e);
    expect(d.isEdit, isTrue);
    expect(d.category, isNull);
    expect(d.capacity, '12');
    expect(d.registeredCount, 4);
    expect(d.imageUrl, 'https://img');
    expect(d.sameAs(EventDraft.fromEvent(e)), isTrue);
    expect(d.copyWith(title: 'Atelier bis').sameAs(d), isFalse);
  });

  group('prix sur place (R08)', () {
    test('paidOnSite null : incomplet ; oui sans prix : incomplet', () {
      expect(const EventDraft(title: 'x', category: EventCategory.soiree, capacity: '3').isComplete, isFalse);
      final d = EventDraft(
          title: 'x', category: EventCategory.soiree, startAt: DateTime(2026, 10, 3, 19), endAt: DateTime(2026, 10, 3, 22), capacity: '3');
      expect(d.isComplete, isFalse);
      expect(d.copyWith(paidOnSite: true).isComplete, isFalse);
      expect(d.copyWith(paidOnSite: false).isComplete, isTrue);
    });

    test('oui avec 0 : erreur ; oui avec 12,5 : publiable, 12.5', () {
      final zero = _complete().copyWith(paidOnSite: true, onSitePrice: '0');
      expect(zero.errors(_now)[EventField.onSitePrice], 'app.events.form.errors.on-site-price');
      expect(zero.canSubmit(_now), isFalse);
      expect(_complete().copyWith(paidOnSite: true, onSitePrice: 'abc').errors(_now)[EventField.onSitePrice], isNotNull);
      final ok = _complete().copyWith(paidOnSite: true, onSitePrice: '12,5');
      expect(ok.canSubmit(_now), isTrue);
      expect(ok.toFields()['onSitePrice'], 12.5);
      expect(ok.toFields()['paidOnSite'], true);
    });

    test('non avec 20 resté : onSitePrice null, aucune erreur', () {
      final d = _complete().copyWith(paidOnSite: false, onSitePrice: '20');
      expect(d.toFields()['onSitePrice'], isNull);
      expect(d.errors(_now), isEmpty);
    });

    test('fromEvent : ancien évènement → null ; 12.5 → « 12,5 » ; sameAs voit paidOnSite', () {
      final old = EventDraft.fromEvent(EventModel(id: 'e1', title: 'A'));
      expect(old.paidOnSite, isNull);
      expect(old.onSitePrice, '');
      final d = EventDraft.fromEvent(EventModel(id: 'e1', title: 'A', paidOnSite: true, onSitePrice: 12.5));
      expect(d.paidOnSite, isTrue);
      expect(d.onSitePrice, '12,5');
      expect(EventDraft.fromEvent(EventModel(id: 'e1', title: 'A', paidOnSite: true, onSitePrice: 15)).onSitePrice, '15');
      expect(d.copyWith(paidOnSite: false).sameAs(d), isFalse);
    });
  });

  group('lien de réservation', () {
    test('absent : aucune clé émise (règles pas encore déployées), aucune erreur, bouton non gêné', () {
      final d = _complete();
      expect(d.toFields().containsKey('registrationUrl'), isFalse);
      expect(d.errors(_now), isEmpty);
      expect(d.canSubmit(_now), isTrue);
      expect(d.copyWith(registrationUrl: '   ').toFields().containsKey('registrationUrl'), isFalse);
    });

    test('https valide : émis tel quel (espaces retirés), publiable', () {
      final d = _complete().copyWith(registrationUrl: ' https://billetterie.example.com/x ');
      expect(d.errors(_now), isEmpty);
      expect(d.canSubmit(_now), isTrue);
      expect(d.toFields()['registrationUrl'], 'https://billetterie.example.com/x');
    });

    test('http, javascript:, sans hôte, espace, trop long : erreur sous le champ, non publiable', () {
      for (final v in ['http://example.com', 'HTTPS://example.com', 'Https://example.com', 'javascript:alert(1)', 'https://', 'https://exa mple.com', 'pas un lien', 'https://example.com/${'a' * 500}']) {
        final d = _complete().copyWith(registrationUrl: v);
        expect(d.errors(_now)[EventField.registrationUrl], 'app.events.form.errors.registration-url', reason: v);
        expect(d.canSubmit(_now), isFalse, reason: v);
      }
    });

    test('modification : un lien existant effacé part en null ; sans lien d\'origine, la clé reste absente', () {
      final withLink = EventDraft.fromEvent(EventModel(id: 'e1', title: 'A', category: EventCategory.soiree, registrationUrl: 'https://example.com/r'));
      expect(withLink.registrationUrl, 'https://example.com/r');
      expect(withLink.toFields().containsKey('registrationUrl'), isTrue);
      final cleared = withLink.copyWith(registrationUrl: '');
      expect(cleared.toFields().containsKey('registrationUrl'), isTrue);
      expect(cleared.toFields()['registrationUrl'], isNull);
      expect(cleared.sameAs(withLink), isFalse);
      final without = EventDraft.fromEvent(EventModel(id: 'e1', title: 'A', category: EventCategory.soiree));
      expect(without.registrationUrl, '');
      expect(without.toFields().containsKey('registrationUrl'), isFalse);
    });
  });
}
