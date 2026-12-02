import 'dart:typed_data';

import 'package:kirokuvn/core/system/app_storage.dart';

/// In-memory [AppStorage] for tests.
class FakeAppStorage implements AppStorage {
  final files = <String, Uint8List>{};

  @override
  Future<void> saveCover(String fileName, Uint8List bytes) async =>
      files[fileName] = bytes;

  @override
  Future<String?> findCover(String fileName) async =>
      files.containsKey(fileName) ? '/fake/covers/$fileName' : null;

  @override
  Future<void> deleteCover(String fileName) async => files.remove(fileName);
}
