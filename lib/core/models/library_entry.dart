import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';

/// A game together with its cached VNDB metadata (null if not linked or not
/// synced yet). This is what the library screen shows.
class LibraryEntry {
  const LibraryEntry({required this.game, this.metadata});

  final Game game;
  final VnMetadata? metadata;

  /// Title to display: VNDB's title when available, otherwise the user's.
  String get displayTitle => metadata?.title ?? game.title;
}
