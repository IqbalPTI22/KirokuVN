import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:kirokuvn/core/vndb/vndb_exception.dart';
import 'package:kirokuvn/core/covers/cover_store.dart';
import 'package:path/path.dart' as p;

import '../../helpers/fake_app_storage.dart';

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Map<String, dynamic> _vn(String id, String title, {String? cover}) => {
  'results': [
    {
      'id': id,
      'title': title,
      'image': cover == null ? null : {'url': cover},
      'developers': <dynamic>[],
    },
  ],
};

http.Response _image() => http.Response.bytes(
  [1, 2, 3],
  200,
  headers: {'content-type': 'image/jpeg'},
);

void main() {
  late AppDatabase db;
  late FakeAppStorage storage;
  late LibraryRepository repo;
  late Future<http.Response> Function(http.Request) handler;
  late Future<http.Response> Function(http.Request) coverHandler;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    storage = FakeAppStorage();
    handler = (_) async => _json(_vn('v17', 'Ever17'));
    coverHandler = (_) async => _image();
    repo = LibraryRepository(
      database: db,
      vndb: VndbClient(client: MockClient((r) => handler(r))),
      covers: CoverStore(
        storage: storage,
        client: MockClient((r) => coverHandler(r)),
      ),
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
  const coverUrl = 'https://t.vndb.org/cv/43/12343.jpg';

  test('sync downloads the cover and stores its file name', () async {
    handler = (_) async => _json(_vn('v17', 'Ever17', cover: coverUrl));

    await addEver17();

    expect((await db.getMetadata('v17'))?.coverFile, '12343.jpg');
    expect(storage.files.keys, contains('12343.jpg'));
  });

  test('a failed cover download does not fail the sync', () async {
    handler = (_) async => _json(_vn('v17', 'Ever17', cover: coverUrl));
    coverHandler = (_) async => http.Response('nope', 404);

    final result = await repo.addGame(
      title: 'ever17',
      exePath: 'a.exe',
      folderPath: '.',
      vndbId: 'v17',
    );

    expect(result.metadataSynced, isTrue);
    expect((await db.getMetadata('v17'))?.coverFile, isNull);
  });

  test('re-sync keeps the local cover when the url is unchanged', () async {
    var downloads = 0;
    handler = (_) async => _json(_vn('v17', 'Ever17', cover: coverUrl));
    coverHandler = (_) async {
      downloads++;
      return _image();
    };

    await addEver17();
    await repo.syncMetadata('v17');

    expect(downloads, 1);
    expect((await db.getMetadata('v17'))?.coverFile, '12343.jpg');
  });

  test('resolveCover downloads a missing file again', () async {
    handler = (_) async => _json(_vn('v17', 'Ever17', cover: coverUrl));
    await addEver17();
    storage.files.clear();

    final meta = (await db.getMetadata('v17'))!;
    final path = await repo.resolveCover(meta);

    expect(path, isNotNull);
    expect(storage.files.keys, contains('12343.jpg'));
  });

  test(
    'resolveCover returns null when offline and the file is missing',
    () async {
      handler = (_) async => _json(_vn('v17', 'Ever17', cover: coverUrl));
      await addEver17();
      storage.files.clear();
      coverHandler = (_) async => throw http.ClientException('offline');

      final meta = (await db.getMetadata('v17'))!;

      expect(await repo.resolveCover(meta), isNull);
    },
  );
  test(
    'saving edits updates the game and fetches metadata for a new link',
    () async {
      await repo.addGame(title: 'x', exePath: 'a.exe', folderPath: '.');
      final game = (await repo.watchLibrary().first).single.game;

      final complete = await repo.saveEdits(
        game.copyWith(title: 'New title', vndbId: 'v17'),
      );

      expect(complete, isTrue);
      final entry = (await repo.watchLibrary().first).single;
      expect(entry.game.title, 'New title');
      expect(entry.game.vndbId, 'v17');
      expect(entry.metadata?.title, 'Ever17');
    },
  );

  test('unlinking keeps the game and drops the link', () async {
    await addEver17();
    final game = (await repo.watchLibrary().first).single.game;

    await repo.saveEdits(game.copyWith(clearVndbId: true));

    final entry = (await repo.watchLibrary().first).single;
    expect(entry.game.vndbId, isNull);
    expect(entry.metadata, isNull);
  });

  test('a new link is saved even when VNDB is unreachable', () async {
    await repo.addGame(title: 'x', exePath: 'a.exe', folderPath: '.');
    final game = (await repo.watchLibrary().first).single.game;
    handler = (_) async => throw http.ClientException('offline');

    final complete = await repo.saveEdits(game.copyWith(vndbId: 'v17'));

    expect(complete, isFalse);
    expect((await repo.watchLibrary().first).single.game.vndbId, 'v17');
  });

  test(
    'saving does not call VNDB when the metadata is already cached',
    () async {
      await addEver17();
      handler = (_) async => fail('VNDB should not be called');
      final game = (await repo.watchLibrary().first).single.game;

      final complete = await repo.saveEdits(game.copyWith(title: 'Renamed'));

      expect(complete, isTrue);
      expect((await repo.watchLibrary().first).single.game.title, 'Renamed');
    },
  );
  test(
    'finds a game by its executable, ignoring case and slash direction',
    () async {
      final windowsRepo = LibraryRepository(
        database: db,
        vndb: VndbClient(client: MockClient((r) => handler(r))),
        covers: CoverStore(
          storage: storage,
          client: MockClient((r) => coverHandler(r)),
        ),
        pathContext: p.Context(style: p.Style.windows),
      );
      await windowsRepo.addGame(
        title: 'x',
        exePath: r'C:\Games\Ever17\ever17.exe',
        folderPath: r'C:\Games\Ever17',
      );

      final found = await windowsRepo.findGameByExe(
        'c:/games/EVER17/ever17.exe',
      );

      expect(found?.title, 'x');
      expect(await windowsRepo.findGameByExe(r'C:\Games\Other\o.exe'), isNull);
    },
  );
}
