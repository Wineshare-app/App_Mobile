import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('distanceMeters : Le Barav → La Cave d\'Or ≈ 445 m', () {
    final d = distanceMeters(48.8656, 2.3644, 48.8649, 2.3703);
    expect(d, closeTo(440, 15));
  });
  test('distanceMeters : même point = 0', () => expect(distanceMeters(48.8656, 2.3644, 48.8656, 2.3644), 0));
  test('formatDistance', () {
    expect(formatDistance(40), '40 m');
    expect(formatDistance(999), '999 m');
    expect(formatDistance(1234), '1,2 km');
    expect(formatDistance(12345), '12 km');
  });
  test('normalize : minuscules sans accents', () => expect(normalize('Château Margaux É'), 'chateau margaux e'));
}
