import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/test_services.dart';

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200);

final _ever17 = {
  'results': [
    {'id': 'v17', 'title': 'Ever17', 'image': null, 'developers': <dynamic>[]},
  ],
};

void main() {
  late AppDatabase db;
  late AppServices services;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    services = testServices(db: db, vndb: (_) async => _json(_ever17));
  });

  tearDown(() => db.close());

  /// Library with Alpha, Beta, Gamma (not linked) and Ever17 (linked).
  Future<void> pumpLibrary(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      for (final title in ['Gamma', 'Alpha', 'Beta']) {
        await services.repository.addGame(
          title: title,
          exePath: '$title.exe',
          folderPath: '.',
        );
      }
      await services.repository.addGame(
        title: 'ever',
        exePath: 'e.exe',
        folderPath: '.',
        vndbId: 'v17',
      );
    });
    await tester.pumpWidget(KirokuApp(services: services));
    await tester.pumpAndSettle();
  }

  Future<void> removeApp(WidgetTester tester) async {
    // Cancel the database stream before the test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  }

  double left(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dx;

  testWidgets('lists games sorted by title', (tester) async {
    await pumpLibrary(tester);

    expect(left(tester, 'Alpha'), lessThan(left(tester, 'Beta')));
    expect(left(tester, 'Beta'), lessThan(left(tester, 'Ever17')));
    expect(left(tester, 'Ever17'), lessThan(left(tester, 'Gamma')));
    await removeApp(tester);
  });

  testWidgets('the arrow reverses the order', (tester) async {
    await pumpLibrary(tester);

    await tester.tap(find.byIcon(Icons.arrow_upward));
    await tester.pump();

    expect(left(tester, 'Gamma'), lessThan(left(tester, 'Alpha')));
    await removeApp(tester);
  });

  testWidgets('searching narrows the grid and shows a count', (tester) async {
    await pumpLibrary(tester);

    await tester.enterText(find.byType(TextField), 'alp');
    await tester.pump();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
    expect(find.text('1 of 4 games'), findsOneWidget);
    await removeApp(tester);
  });

  testWidgets('a search with no result can be cleared', (tester) async {
    await pumpLibrary(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump();
    expect(find.text('No games match your search'), findsOneWidget);

    await tester.tap(find.text('Clear search and filters'));
    await tester.pump();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('No games match your search'), findsNothing);
    await removeApp(tester);
  });

  testWidgets('the link filter separates linked and unlinked games', (
    tester,
  ) async {
    await pumpLibrary(tester);

    await tester.tap(find.text('Linked'));
    await tester.pump();
    expect(find.text('Ever17'), findsOneWidget);
    expect(find.text('Alpha'), findsNothing);

    await tester.tap(find.text('Not linked'));
    await tester.pump();
    expect(find.text('Ever17'), findsNothing);
    expect(find.text('Alpha'), findsOneWidget);
    await removeApp(tester);
  });
}
