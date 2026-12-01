import 'dart:math';

const String kReferralAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const int kReferralLength = 6;

String generateReferralCode({Random? random}) {
  final rng = random ?? Random.secure();
  return List.generate(kReferralLength, (_) => kReferralAlphabet[rng.nextInt(kReferralAlphabet.length)]).join();
}

bool isValidReferralCode(String code) => RegExp('^[$kReferralAlphabet]{$kReferralLength}\$').hasMatch(code.toUpperCase());
