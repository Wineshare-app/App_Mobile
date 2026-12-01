import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('seules les photos JPEG sont réduites avant l\'envoi : vidéos, PDF et inconnus partent tels quels', () {
    expect(isShrinkablePhoto('image/jpeg'), isTrue);
    expect(isShrinkablePhoto('video/mp4'), isFalse);
    expect(isShrinkablePhoto('application/pdf'), isFalse);
    expect(isShrinkablePhoto('image/png'), isFalse, reason: 'un PNG peut porter de la transparence : jamais recompressé');
    expect(isShrinkablePhoto(null), isFalse);
  });
}
