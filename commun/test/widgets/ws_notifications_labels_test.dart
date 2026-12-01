import 'package:flutter_test/flutter_test.dart';

import 'ws_notifications_support.dart';

void main() {
  // Ancienneté courte de la liste (p-010) : « 25min », « 1h », « 2j ».
  group('WsNotificationsLabels.age', () {
    final now = DateTime(2026, 10, 19, 12);
    String age(Duration ago) => testLabels.age(now.subtract(ago), now: now);

    test('minutes, heures, jours', () {
      expect(age(const Duration(minutes: 25)), '25min');
      expect(age(const Duration(minutes: 59, seconds: 59)), '59min');
      expect(age(const Duration(hours: 1)), '1h');
      expect(age(const Duration(hours: 3, minutes: 40)), '3h');
      expect(age(const Duration(days: 2)), '2j');
    });

    test('moins d\'une minute, horodatage en attente ou dans le futur : « À l\'instant »', () {
      expect(age(const Duration(seconds: 30)), 'À l\'instant');
      expect(testLabels.age(null, now: now), 'À l\'instant');
      expect(testLabels.age(now.add(const Duration(minutes: 3)), now: now), 'À l\'instant'); // horloge du téléphone en retard
    });

    test('au-delà d\'une semaine : la date', () {
      expect(age(const Duration(days: 10)), '09/10/2026');
    });
  });
}
