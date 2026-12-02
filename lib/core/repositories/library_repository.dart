import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/vndb/vn_search_result.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';

/// Result of adding a game.
class AddGameResult {
  const AddGameResult({required this.gameId, required this.metadataSynced});

  final int gameId;

  /// False when the game has no VNDB link yet, or VNDB could not be reached.
  /// The game is saved either way and can be synced later.
  final bool metadataSynced;
}

/// Combines the local database and the VNDB client. The UI talks to this
/// class only (see docs/ARCHITECTURE.md).
class LibraryRepository {
  LibraryRepository({required AppDatabase database, required this._vndb})
    : _db = database;

  final AppDatabase _db;
  final VndbClient _vndb;

  /// The library, read from the local database only, so it works offline.
  Stream<List<LibraryEntry>> watchLibrary() => _db.watchLibrary();

  /// Searches VNDB. Throws [VndbException] on failure.
  Future<List<VnSearchResult>> searchVndb(String query) =>
      _vndb.searchVn(query);

  /// Saves a game. If [vndbId] is given, tries to fetch its metadata, but a
  /// VNDB failure never prevents the game from being saved.
  Future<AddGameResult> addGame({
    required String title,
    required String exePath,
    required String folderPath,
    String? vndbId,
  }) async {
    final id = await _db.insertGame(
      title: title,
      exePath: exePath,
      folderPath: folderPath,
      vndbId: vndbId,
    );
    final synced = vndbId != null && await _trySync(vndbId);
    return AddGameResult(gameId: id, metadataSynced: synced);
  }

  /// Links an existing game to a VN and fetches its metadata.
  /// Returns false if the link was saved but VNDB could not be reached.
  Future<bool> linkGame(int gameId, String vndbId) async {
    final game = await _db.getGame(gameId);
    if (game == null) {
      throw ArgumentError.value(gameId, 'gameId', 'No such game');
    }
    await _db.updateGame(game.copyWith(vndbId: vndbId));
    return _trySync(vndbId);
  }

  /// Fetches fresh metadata and replaces the cache row. Only the cache is
  /// touched, never user-owned data. If the request fails, the old cache
  /// stays as it was and a [VndbException] is thrown.
  Future<void> syncMetadata(String vndbId) async {
    final fresh = await _vndb.fetchMetadata(vndbId);
    if (fresh == null) {
      throw VndbException('VNDB has no entry with id $vndbId.');
    }
    // TODO(#21): keep the local cover file when the cover URL is unchanged.
    await _db.upsertMetadata(fresh);
  }

  Future<bool> updateGame(Game game) => _db.updateGame(game);

  /// Removes the entry from the library. Game files on disk are never touched.
  Future<void> removeGame(int id) => _db.deleteGame(id);

  Future<bool> _trySync(String vndbId) async {
    try {
      await syncMetadata(vndbId);
      return true;
    } on VndbException {
      return false;
    }
  }
}
