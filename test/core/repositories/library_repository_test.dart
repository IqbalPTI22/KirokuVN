import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Map<String, dynamic> _vn(String id, String title) => {
  'results': [
    {'id': id, 'title': title, 'image': null, 'developers': <dynamic>[]},
  ],
};

void main() {
  late AppDatabase db;
  late LibraryRepository repo;
  late Future<http.Response> Function(http.Request) handler;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    handler = (_) async => _json(_vn('v17', 'Ever17'));
    repo = LibraryRepository(
      database: db,
      vndb: VndbClient(client: MockClient((r) => handler(r))),
    );
  });

  tearDown(() => db.close());

  Future<int> addEver17() async {
    final result = await repo.addGame(
      title: 'ever17',
      exePath: r'C:\Games\Ever17\ever17.exe',
      folderPath: r'C:\Games\Ever17',
      vndbId: 'v17',
    );
    return result.gameId;
  }

  test('adding a linked game fetches and stores metadata', () async {
    final result = await repo.addGame(
      title: 'ever17',
      exePath: r'C:\Games\Ever17\ever17.exe',
      folderPath: r'C:\Games\Ever17',
      vndbId: 'v17',
    );

    expect(result.metadataSynced, isTrue);
    final entries = await repo.watchLibrary().first;
    expect(entries.single.metadata?.title, 'Ever17');
    expect(entries.single.displayTitle, 'Ever17');
  });

  test('adding a game without a link needs no network', () async {
    handler = (_) async => fail('VNDB should not be called');

    final result = await repo.addGame(
      title: 'Unlinked',
      exePath: 'a.exe',
      folderPath: '.',
    );

    expect(result.metadataSynced, isFalse);
    final entries = await repo.watchLibrary().first;
    expect(entries.single.metadata, isNull);
    expect(entries.single.displayTitle, 'Unlinked');
  });

  test('game is still saved when VNDB is unreachable', () async {
    handler = (_) async => throw http.ClientException('offline');

    final result = await repo.addGame(
      title: 'ever17',
      exePath: 'a.exe',
      folderPath: '.',
      vndbId: 'v17',
    );

    expect(result.metadataSynced, isFalse);
    final entries = await repo.watchLibrary().first;
    expect(entries.single.game.vndbId, 'v17');
    expect(entries.single.metadata, isNull);
  });

  test('the library still shows cached metadata while offline', () async {
    await addEver17();
    handler = (_) async => throw http.ClientException('offline');

    final entries = await repo.watchLibrary().first;
    expect(entries.single.metadata?.title, 'Ever17');
  });

  test('a failed re-sync leaves the cache untouched', () async {
    await addEver17();
    handler = (_) async => http.Response('error', 500);

    await expectLater(repo.syncMetadata('v17'), throwsA(isA<VndbException>()));
    expect((await db.getMetadata('v17'))?.title, 'Ever17');
  });

  test('a successful re-sync replaces the cache', () async {
    await addEver17();
    handler = (_) async => _json(_vn('v17', 'Ever17 (updated)'));

    await repo.syncMetadata('v17');

    expect((await db.getMetadata('v17'))?.title, 'Ever17 (updated)');
  });

  test('syncing an unknown id throws', () async {
    handler = (_) async => _json({'results': <dynamic>[]});

    await expectLater(repo.syncMetadata('v0'), throwsA(isA<VndbException>()));
  });

  test(
    'linking an existing game saves the link and fetches metadata',
    () async {
      final id = (await repo.addGame(
        title: 'later',
        exePath: 'a.exe',
        folderPath: '.',
      )).gameId;

      final synced = await repo.linkGame(id, 'v17');

      expect(synced, isTrue);
      final entry = (await repo.watchLibrary().first).single;
      expect(entry.game.vndbId, 'v17');
      expect(entry.metadata?.title, 'Ever17');
    },
  );

  test('two games can share one metadata cache row', () async {
    await addEver17();
    await repo.addGame(
      title: 'ever17 remaster',
      exePath: 'b.exe',
      folderPath: '.',
      vndbId: 'v17',
    );

    final entries = await repo.watchLibrary().first;
    expect(entries, hasLength(2));
    expect(entries.every((e) => e.metadata?.title == 'Ever17'), isTrue);
  });

  test('removing a game removes it from the library', () async {
    final id = await addEver17();

    await repo.removeGame(id);

    expect(await repo.watchLibrary().first, isEmpty);
  });
}
