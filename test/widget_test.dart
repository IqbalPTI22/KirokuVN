import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/core/covers/cover_store.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:kirokuvn/core/repositories/library_repository.dart';
import 'package:kirokuvn/core/vndb/vndb_client.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_app_storage.dart';

void main() {
  testWidgets('shows the empty library state on first launch', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final offline = MockClient((_) async => throw http.ClientException('x'));
    final repository = LibraryRepository(
      database: db,
      vndb: VndbClient(client: offline),
      covers: CoverStore(storage: FakeAppStorage(), client: offline),
    );

    await tester.pumpWidget(KirokuApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Add game'), findsOneWidget);

    // Remove the screen so the database stream is cancelled before the
    // test ends.
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
