import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/core/models/game.dart';
import 'package:kirokuvn/core/models/library_entry.dart';
import 'package:kirokuvn/core/models/vn_metadata.dart';
import 'package:kirokuvn/ui/library/library_grid.dart';
import 'package:material_ui/material_ui.dart';

LibraryEntry _entry(int id, String title, {VnMetadata? metadata}) {
  return LibraryEntry(
    game: Game(
      id: id,
      title: title,
      exePath: 'a.exe',
      folderPath: '.',
      addedAt: DateTime(2026),
    ),
    metadata: metadata,
  );
}

Widget _app(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  final linked = _entry(
    2,
    'Beta',
    metadata: VnMetadata(
      vndbId: 'v1',
      title: 'Beta (VNDB)',
      syncedAt: DateTime(2026),
    ),
  );

  testWidgets('shows one card per game using the display title', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        LibraryGrid(
          entries: [_entry(1, 'Alpha'), linked],
          resolveCover: (_) async => null,
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta (VNDB)'), findsOneWidget);
    expect(find.text('Beta'), findsNothing);
  });

  testWidgets('only linked games ask for a cover', (tester) async {
    var calls = 0;
    await tester.pumpWidget(
      _app(
        LibraryGrid(
          entries: [_entry(1, 'Alpha'), linked],
          resolveCover: (_) async {
            calls++;
            return null;
          },
        ),
      ),
    );
    await tester.pump();

    expect(calls, 1);
  });
}
