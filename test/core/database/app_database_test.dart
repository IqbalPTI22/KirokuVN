import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('inserts and reads a game without a VNDB link', () async {
    await db.insertGame(
      title: 'Test Game',
      exePath: r'C:\Games\Test\game.exe',
      folderPath: r'C:\Games\Test',
    );

    final games = await db.watchGames().first;
    expect(games.single.title, 'Test Game');
    expect(games.single.vndbId, isNull);
  });

  test('deletes a game', () async {
    final id = await db.insertGame(
      title: 'Temp',
      exePath: 'a.exe',
      folderPath: '.',
    );
    await db.deleteGame(id);
    expect(await db.watchGames().first, isEmpty);
  });

  test('upserts metadata and keeps nullable fields null', () async {
    final meta = VnMetadata(
      vndbId: 'v17',
      title: 'Ever17',
      developers: const ['KID'],
      syncedAt: DateTime.now(),
    );
    await db.upsertMetadata(meta);
    await db.upsertMetadata(meta); // second call must update, not fail

    final stored = await db.getMetadata('v17');
    expect(stored?.title, 'Ever17');
    expect(stored?.developers, ['KID']);
    expect(stored?.description, isNull);
  });
}
