import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/app.dart';
import 'package:kirokuvn/app_services.dart';
import 'package:kirokuvn/core/database/app_database.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

import '../../helpers/fake_file_picker.dart';
import '../../helpers/test_services.dart';

void main() {
  final exe = p.join('Games', 'Ever17', 'ever17.exe');
  late AppDatabase db;
  late AppServices services;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    services = testServices(
      db: db,
      filePicker: FakeFilePicker(exePath: exe),
    );
  });

  tearDown(() => db.close());

  testWidgets('asks before adding the same game file again', (tester) async {
    tester.view.physicalSize = const Size(1000, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(
      () => services.repository.addGame(
        title: 'First copy',
        exePath: exe,
        folderPath: p.dirname(exe),
      ),
    );
    await tester.pumpWidget(KirokuApp(services: services));
    await tester.pumpAndSettle();

    // Choose the same .exe that is already in the library.
    await tester.tap(find.text('Add game'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose .exe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add without linking'));
    await tester.pumpAndSettle();

    expect(find.text('Already in your library'), findsOneWidget);

    // Cancel: still on the add page, nothing added.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Choose .exe'), findsOneWidget);

    // Confirm: the game is added a second time.
    await tester.tap(find.text('Add without linking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add anyway'));
    await tester.pumpAndSettle();

    expect(find.text('First copy'), findsOneWidget);
    expect(find.text('Ever17'), findsOneWidget); // title from the folder name

    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });
}
