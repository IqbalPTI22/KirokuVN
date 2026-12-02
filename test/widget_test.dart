import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/test_services.dart';

void main() {
  testWidgets('shows the empty library state on first launch', (
    WidgetTester tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(KirokuApp(services: testServices(db: db)));
    await tester.pumpAndSettle();

    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Add game'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
