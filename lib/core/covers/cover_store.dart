import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:kirokuvn/core/system/app_storage.dart';

/// Downloads cover images and keeps them in [AppStorage] so the library
/// works offline. Contains no OS-specific code.
class CoverStore {
  CoverStore({required AppStorage storage, http.Client? client})
    : _storage = storage,
      _client = client ?? http.Client();

  static const _timeout = Duration(seconds: 20);
  static const _maxBytes = 10 * 1024 * 1024;

  /// Plain file names only; must not start with a dot.
  static final _safeName = RegExp(r'^[A-Za-z0-9_-][A-Za-z0-9._-]*$');

  final AppStorage _storage;
  final http.Client _client;

  /// Downloads [url] and returns the stored file name, or null if anything
  /// goes wrong (offline, not an image, too large, ...). Never throws.
  Future<String?> download(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.pathSegments.isEmpty) {
      return null;
    }
    final fileName = uri.pathSegments.last;
    if (!_safeName.hasMatch(fileName)) return null;

    try {
      final response = await _client.get(uri).timeout(_timeout);
      final type = response.headers['content-type'] ?? '';
      final bytes = response.bodyBytes;
      if (response.statusCode != 200 ||
          !type.startsWith('image/') ||
          bytes.isEmpty ||
          bytes.length > _maxBytes) {
        return null;
      }
      await _storage.saveCover(fileName, bytes);
      return fileName;
    } on Exception {
      return null;
    }
  }

  /// Full path of a stored cover, or null if the file is missing.
  Future<String?> pathOf(String fileName) => _storage.findCover(fileName);
}
