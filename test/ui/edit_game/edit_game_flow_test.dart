import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../helpers/test_services.dart';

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

Future<http.Response> _vndb(http.Request request) async {
  final body = jsonDecode(request.body) as Map<String, dynamic>;
  final filters = body['filters'] as List<dynamic>;
  return _json(filters.first == 'search' ? _searchResponse : _metadataResponse);
}

void main() {
  late AppDatabase db;
  late AppServices services;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    services = testServices(db: db, vndb: _vndb);
  });

  tearDown(() => db.close());

  /// Adds a game, opens the app, then the game's detail page and its edit
  /// page.
  Future<void> openEdit(
    WidgetTester tester, {
    required String title,
    String? vndbId,
  }) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(
      () => services.repository.addGame(
        title: title,
        exePath: p.join('Games', 'Ever17', 'ever17.exe'),
        folderPath: p.join('Games', 'Ever17'),
        vndbId: vndbId,
      ),
    );
    await tester.pumpWidget(KirokuApp(services: services));
    await tester.pumpAndSettle();
    await tester.tap(find.text(vndbId == null ? title : 'Ever17'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
  }

  Future<void> removeApp(WidgetTester tester) async {
    // Cancel the database streams before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  testWidgets('changing the title of an unlinked game', (tester) async {
    await openEdit(tester, title: 'Old name');

    await tester.enterText(find.byType(TextField), 'New name');
    await tester.pump();
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('New name'), findsOneWidget); // detail page heading
    await removeApp(tester);
  });

  testWidgets('linking an unlinked game to VNDB', (tester) async {
    await openEdit(tester, title: 'Old name');
    expect(find.text('Not linked to VNDB.'), findsOneWidget);

    await tester.tap(find.text('Link to VNDB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ever17 -the out of infinity-'));
    await tester.pump();
    expect(find.textContaining('Linked to Ever17 -the out'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.text('Open on VNDB'), findsOneWidget); // detail page
    expect(find.text('Ever17'), findsOneWidget);
    await removeApp(tester);
  });

  testWidgets('unlinking a game keeps it in the library', (tester) async {
    await openEdit(tester, title: 'ever', vndbId: 'v17');

    await tester.tap(find.text('Unlink'));
    await tester.pump();
    expect(find.text('Not linked to VNDB.'), findsOneWidget);

    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Not linked to VNDB'), findsOneWidget);
    expect(find.text('Open on VNDB'), findsNothing);
    expect(find.text('ever'), findsOneWidget); // the user's own title again
    await removeApp(tester);
  });
}
