import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:kirokuvn/core/database/tables.dart';
import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:kirokuvn/core/models/library_entry.dart';

part 'app_database.g.dart';

/// Local database. The connection is injected so that `core` stays free of
/// OS-specific code (see docs/ARCHITECTURE.md).
@DriftDatabase(tables: [Games, VnMetadataEntries])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  // --- games ---

  Stream<List<Game>> watchGames() {
    final query = select(games)..orderBy([(t) => OrderingTerm.asc(t.title)]);
    return query.watch().map((rows) => rows.map(_toGame).toList());
  }

  /// Every game joined with its cached metadata (if any). Emits again when
  /// either table changes.
  Stream<List<LibraryEntry>> watchLibrary() {
    final query = select(games).join([
      leftOuterJoin(
        vnMetadataEntries,
        vnMetadataEntries.vndbId.equalsExp(games.vndbId),
      ),
    ])..orderBy([OrderingTerm.asc(games.title)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        final meta = row.readTableOrNull(vnMetadataEntries);
        return LibraryEntry(
          game: _toGame(row.readTable(games)),
          metadata: meta == null ? null : _toMetadata(meta),
        );
      }).toList();
    });
  }

  Future<Game?> getGame(int id) async {
    final row = await (select(
      games,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toGame(row);
  }

  Future<List<Game>> getGames() async {
    final rows = await select(games).get();
    return rows.map(_toGame).toList();
  }

  Future<int> insertGame({
    required String title,
    required String exePath,
    required String folderPath,
    String? vndbId,
  }) {
    return into(games).insert(
      GamesCompanion.insert(
        title: title,
        exePath: exePath,
        folderPath: folderPath,
        vndbId: Value(vndbId),
        addedAt: _toUnix(DateTime.now()),
      ),
    );
  }

  Future<bool> updateGame(Game game) {
    return update(games).replace(
      GamesCompanion(
        id: Value(game.id),
        title: Value(game.title),
        exePath: Value(game.exePath),
        folderPath: Value(game.folderPath),
        vndbId: Value(game.vndbId),
        addedAt: Value(_toUnix(game.addedAt)),
      ),
    );
  }

  Future<int> deleteGame(int id) {
    return (delete(games)..where((t) => t.id.equals(id))).go();
  }

  // --- cached VNDB metadata ---

  Future<VnMetadata?> getMetadata(String vndbId) async {
    final row = await (select(
      vnMetadataEntries,
    )..where((t) => t.vndbId.equals(vndbId))).getSingleOrNull();
    return row == null ? null : _toMetadata(row);
  }

  Future<void> upsertMetadata(VnMetadata m) {
    return into(vnMetadataEntries).insertOnConflictUpdate(
      VnMetadataEntriesCompanion(
        vndbId: Value(m.vndbId),
        title: Value(m.title),
        altTitle: Value(m.altTitle),
        released: Value(m.released),
        lengthMinutes: Value(m.lengthMinutes),
        lengthVotes: Value(m.lengthVotes),
        lengthRating: Value(m.lengthRating),
        description: Value(m.description),
        developers: Value(jsonEncode(m.developers)),
        coverUrl: Value(m.coverUrl),
        coverFile: Value(m.coverFile),
        syncedAt: Value(_toUnix(m.syncedAt)),
      ),
    );
  }

  // --- mapping ---

  static int _toUnix(DateTime t) => t.millisecondsSinceEpoch ~/ 1000;
  static DateTime _fromUnix(int s) =>
      DateTime.fromMillisecondsSinceEpoch(s * 1000);

  static Game _toGame(GameRow r) => Game(
    id: r.id,
    title: r.title,
    exePath: r.exePath,
    folderPath: r.folderPath,
    vndbId: r.vndbId,
    addedAt: _fromUnix(r.addedAt),
  );

  static VnMetadata _toMetadata(VnMetadataRow r) => VnMetadata(
    vndbId: r.vndbId,
    title: r.title,
    altTitle: r.altTitle,
    released: r.released,
    lengthMinutes: r.lengthMinutes,
    lengthVotes: r.lengthVotes,
    lengthRating: r.lengthRating,
    description: r.description,
    developers: r.developers == null
        ? const []
        : (jsonDecode(r.developers!) as List).cast<String>(),
    coverUrl: r.coverUrl,
    coverFile: r.coverFile,
    syncedAt: _fromUnix(r.syncedAt),
  );
}
