import 'dart:io';
import 'dart:typed_data';

import 'package:kirokuvn/core/system/app_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Stores covers in `<app data>/covers/`. The base folder can be replaced
/// for tests.
class WindowsAppStorage implements AppStorage {
  WindowsAppStorage({Future<Directory> Function()? baseDirectory})
    : _baseDirectory = baseDirectory ?? getApplicationSupportDirectory;

  final Future<Directory> Function() _baseDirectory;

  @override
  Future<void> saveCover(String fileName, Uint8List bytes) async {
    final file = await _coverFile(fileName);
    await file.parent.create(recursive: true);
    // Write to a temp file first so a half-written image is never mistaken
    // for a valid cover.
    final temp = File('${file.path}.tmp');
    await temp.writeAsBytes(bytes, flush: true);
    await temp.rename(file.path);
  }

  @override
  Future<String?> findCover(String fileName) async {
    final file = await _coverFile(fileName);
    return await file.exists() ? file.path : null;
  }

  @override
  Future<void> deleteCover(String fileName) async {
    final file = await _coverFile(fileName);
    if (await file.exists()) await file.delete();
  }

  Future<File> _coverFile(String fileName) async {
    if (fileName.isEmpty ||
        fileName.startsWith('.') ||
        p.basename(fileName) != fileName) {
      throw ArgumentError.value(fileName, 'fileName', 'Not a plain file name');
    }
    final base = await _baseDirectory();
    return File(p.join(base.path, 'covers', fileName));
  }
}
