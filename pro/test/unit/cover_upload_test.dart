import 'dart:io';
import 'package:commun/commun.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wineshare_pro/controller/cover_upload.dart';

class _Storage extends MediaStorage {
  final uploaded = <String>[];
  @override
  Future<String> upload({required String path, required File file, String? contentType, void Function(double progress)? onProgress}) async {
    uploaded.add(path);
    onProgress?.call(0.5);
    return 'https://cdn/$path';
  }
}

void main() {
  test('uploadCover range la couverture sous {dossier}/{établissement}/{millis}.jpg', () async {
    final storage = _Storage();
    final cover = await uploadCover(storage, folder: 'events', establishmentId: 'le-barav', file: File('x.jpg'));
    expect(cover.path, matches(RegExp(r'^events/le-barav/\d+\.jpg$')));
    expect(cover.url, 'https://cdn/${cover.path}');
    expect(storage.uploaded, [cover.path]);
  });

  test('uploadCover transmet l\'avancement de l\'envoi', () async {
    final seen = <double>[];
    await uploadCover(_Storage(), folder: 'events', establishmentId: 'le-barav', file: File('x.jpg'), onProgress: seen.add);
    expect(seen, [0.5]);
  });
}
