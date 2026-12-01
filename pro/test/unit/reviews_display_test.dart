import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/util/reviews_display.dart';

void main() {
  test('formatRating : une décimale, virgule', () {
    expect(formatRating(4.2), '4,2');
    expect(formatRating(5), '5,0');
    expect(formatRating(0), '0,0');
  });

  test('validateReply : vide ou blanc refusé, texte accepté', () {
    expect(validateReply(''), 'app.reviews.reply-sheet.error-empty');
    expect(validateReply('   \n'), 'app.reviews.reply-sheet.error-empty');
    expect(validateReply('Merci pour votre visite !'), isNull);
  });
}
