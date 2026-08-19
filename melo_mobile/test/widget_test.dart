import 'package:flutter_test/flutter_test.dart';
import 'package:melo_mobile/main.dart';

void main() {
  testWidgets('MeloApp smoke test - verifies library screen title and navigation', (WidgetTester tester) async {
    // Build MELO app and trigger a frame.
    await tester.pumpWidget(const MeloApp());

    // Verify that MELO Library title renders
    expect(find.text('MELO Library'), findsOneWidget);
    expect(find.text('Tracks'), findsOneWidget);
    expect(find.text('Albums'), findsOneWidget);
    expect(find.text('Artists'), findsOneWidget);
  });
}
