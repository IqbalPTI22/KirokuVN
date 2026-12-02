import 'dart:typed_data';

/// Where the app keeps its own files (cached covers). Implementations live
/// in `platform` because the data folder is OS-specific.
///
/// File names are plain names such as `12343.jpg`, never paths.
abstract interface class AppStorage {
  /// Saves [bytes] as a cover image named [fileName]. Replaces any existing
  /// file with that name. Throws [ArgumentError] for an unsafe name.
  Future<void> saveCover(String fileName, Uint8List bytes);

  /// Full path of the cover, or null if the file does not exist.
  Future<String?> findCover(String fileName);

  Future<void> deleteCover(String fileName);
}
