import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/covers/cover_store.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../helpers/fake_app_storage.dart';
import '../../helpers/fake_file_picker.dart';

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

final _searchResponse = {
  'results': [
    {
      'id': 'v17',
      'title': 'Ever17 -the out of infinity-',
      'alttitle': null,
      'released': '2002-08-29',
      'image': null,
    },
  ],
};

final _metadataResponse = {
  'results': [
    {'id': 'v17', 'title': 'Ever17', 'image': null, 'developers': <dynamic>[]},
  ],
};

Future<void> _pumpApp(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) vndbHandler,
) async {
  // A tall window so the whole add game page is built (a ListView only
  // builds what is visible).
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final offline = MockClient((_) async => throw http.ClientException('x'));

  final services = AppServices(
    repository: LibraryRepository(
      database: db,
      vndb: VndbClient(client: MockClient(vndbHandler)),
      covers: CoverStore(storage: FakeAppStorage(), client: offline),
    ),
    filePicker: FakeFilePicker(
      exePath: p.join('Games', 'Ever17', 'ever17.exe'),
    ),
  );

  await tester.pumpWidget(KirokuApp(services: services));
  await tester.pumpAndSettle();
}

Future<void> _openAddGameAndPickFile(WidgetTester tester) async {
  await tester.tap(find.text('Add game'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Choose .exe'));
  await tester.pumpAndSettle();
}

Future<void> _removeApp(WidgetTester tester) async {
  // Cancel the database stream before the test ends.
  await tester.pumpWidget(const SizedBox());
  await tester.pump(Duration.zero);
}

void main() {
  testWidgets('adds a game linked to VNDB, searching by the folder name', (
    tester,
  ) async {
    String? searched;
    await _pumpApp(tester, (request) async {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      final filters = body['filters'] as List<dynamic>;
      if (filters.first == 'search') {
        searched = filters.last as String;
        return _json(_searchResponse);
      }
      return _json(_metadataResponse);
    });

    await _openAddGameAndPickFile(tester);

    expect(searched, 'Ever17'); // folder name, not the exe name
    await tester.tap(find.text('Ever17 -the out of infinity-'));
    await tester.pump();
    await tester.tap(find.text('Add to library'));
    await tester.pumpAndSettle();

    expect(find.text('Ever17'), findsOneWidget); // the new card
    await _removeApp(tester);
  });

  testWidgets('adds a game without linking when VNDB is unreachable', (
    tester,
  ) async {
    await _pumpApp(tester, (_) async => throw http.ClientException('offline'));

    await _openAddGameAndPickFile(tester);

    expect(find.textContaining('Could not reach VNDB'), findsOneWidget);
    await tester.tap(find.text('Add without linking'));
    await tester.pumpAndSettle();

    expect(find.text('Ever17'), findsOneWidget); // title guessed from folder
    await _removeApp(tester);
  });
}
