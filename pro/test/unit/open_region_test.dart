import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/open_region.dart';

void main() {
  test('Île-de-France : les huit départements sont ouverts', () {
    for (final cp in ['75003', '77000', '78000', '91000', '92100', '93100', '94000', '95000']) {
      expect(isOpenPostalCode(cp), isTrue, reason: cp);
    }
  });

  test('Bretagne et autres régions : fermées', () {
    for (final cp in ['35000', '29200', '22000', '56000', '69001', '13001', '20000', '97100', '98000']) {
      expect(isOpenPostalCode(cp), isFalse, reason: cp);
    }
  });

  test('code invalide : fermé, sans lever', () {
    for (final cp in ['', '7500', '750031', 'abcde', '75 03']) {
      expect(isOpenPostalCode(cp), isFalse, reason: cp);
    }
    expect(isOpenPostalCode(' 75003 '), isTrue);
  });

  test('département : outre-mer sur trois chiffres', () {
    expect(departmentOfPostalCode('97100'), '971');
    expect(departmentOfPostalCode('75003'), '75');
    expect(departmentOfPostalCode('x'), isNull);
  });
}
