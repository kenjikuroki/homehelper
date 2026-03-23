import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:homehelper/main.dart';

void main() {
  testWidgets('App startup smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: HelperNoteApp()));

    // Wait for the navigation to settle
    await tester.pumpAndSettle();

    // Verify that the app starts up without crashing
    expect(find.text('ホーム'), findsWidgets);
  });
}
