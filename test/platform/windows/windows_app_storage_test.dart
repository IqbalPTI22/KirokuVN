import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/platform/windows/windows_app_storage.dart';

void main() {
  late Directory dir;
  late WindowsAppStorage storage;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('kirokuvn_storage');
    storage = WindowsAppStorage(baseDirectory: () async => dir);
  });

  tearDown(() => dir.delete(recursive: true));

  test('saves a cover and finds it again', () async {
    await storage.saveCover('1.jpg', Uint8List.fromList([1, 2, 3]));

    final path = await storage.findCover('1.jpg');
    expect(path, isNotNull);
    expect(await File(path!).readAsBytes(), [1, 2, 3]);
  });

  test('replaces an existing cover', () async {
    await storage.saveCover('1.jpg', Uint8List.fromList([1]));
    await storage.saveCover('1.jpg', Uint8List.fromList([9, 9]));

    expect(await File((await storage.findCover('1.jpg'))!).readAsBytes(), [
      9,
      9,
    ]);
  });

  test('findCover returns null for a missing file', () async {
    expect(await storage.findCover('nope.jpg'), isNull);
  });

  test('deleteCover removes the file and tolerates a missing one', () async {
    await storage.saveCover('1.jpg', Uint8List(1));
    await storage.deleteCover('1.jpg');
    await storage.deleteCover('1.jpg');

    expect(await storage.findCover('1.jpg'), isNull);
  });

  test('rejects names that are not plain file names', () async {
    for (final bad in ['', '../x.jpg', 'a/b.jpg', r'a\b.jpg', '.hidden']) {
      await expectLater(
        storage.saveCover(bad, Uint8List(1)),
        throwsArgumentError,
        reason: bad,
      );
    }
  });
}
