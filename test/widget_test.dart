import 'package:flutter_test/flutter_test.dart';
import 'package:kirokuvn/app.dart';

void main() {
  testWidgets('shows the empty library state on first launch', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KirokuApp());

    expect(find.text('Your library is empty'), findsOneWidget);
    expect(find.text('Add game'), findsOneWidget);
  });
}
