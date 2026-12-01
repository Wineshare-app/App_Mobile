import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare/util/stats_recorder.dart';

/// Laisse s'exécuter les envois tir-et-oublie (microtâches + un tour de boucle).
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test('une seule émission par métrique et par cible dans la session', () async {
    final calls = <Map<String, Object?>>[];
    final recorder = StatsRecorder((payload) async => calls.add(payload));
    recorder.record(StatMetric.profileView, 'le-barav');
    recorder.record(StatMetric.profileView, 'le-barav');
    recorder.record(StatMetric.promoView, 'le-barav');
    recorder.record(StatMetric.profileView, 'autre');
    await _settle();
    expect(calls, [
      {'metric': 'profileView', 'targetId': 'le-barav'},
      {'metric': 'promoView', 'targetId': 'le-barav'},
      {'metric': 'profileView', 'targetId': 'autre'},
    ]);
  });

  test('une cible vide n\'émet rien', () async {
    final calls = <Map<String, Object?>>[];
    StatsRecorder((payload) async => calls.add(payload)).record(StatMetric.click, '');
    await _settle();
    expect(calls, isEmpty);
  });

  test('un échec ne remonte pas, et la même clé est retentée à la prochaine occurrence', () async {
    var fail = true;
    final calls = <Map<String, Object?>>[];
    final recorder = StatsRecorder((payload) async {
      calls.add(payload);
      if (fail) throw Exception('réseau');
    });
    recorder.record(StatMetric.click, 'le-barav');
    await _settle();
    fail = false;
    recorder.record(StatMetric.click, 'le-barav');
    await _settle();
    recorder.record(StatMetric.click, 'le-barav'); // réussi une fois : plus d'envoi
    await _settle();
    expect(calls, hasLength(2));
  });

  test('l\'itinéraire part sous le nom directions', () async {
    final calls = <Map<String, Object?>>[];
    StatsRecorder((payload) async => calls.add(payload)).record(StatMetric.directions, 'le-barav');
    await _settle();
    expect(calls, [
      {'metric': 'directions', 'targetId': 'le-barav'},
    ]);
  });
}
