import 'dart:math';
import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('6 caractères, alphabet sans ambiguïté', () {
    final code = generateReferralCode(random: Random(42));
    expect(code.length, 6);
    expect(RegExp(r'^[ABCDEFGHJKLMNPQRSTUVWXYZ23456789]{6}$').hasMatch(code), isTrue);
  });
  test('déterministe pour une seed, différent pour une autre', () {
    expect(generateReferralCode(random: Random(1)), generateReferralCode(random: Random(1)));
    expect(generateReferralCode(random: Random(1)), isNot(generateReferralCode(random: Random(2))));
  });
  test('validation', () {
    expect(isValidReferralCode('A7K2PQ'), isTrue);
    expect(isValidReferralCode('a7k2pq'), isTrue); // insensible à la casse
    expect(isValidReferralCode('A7K2P'), isFalse);
    expect(isValidReferralCode('A7K2P0'), isFalse); // 0 exclu
  });
}
