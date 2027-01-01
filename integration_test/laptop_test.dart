import 'package:book_borrowing_app/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android reads the isolated Laravel catalog, opens cart and signs out',
    (tester) async {
      const url = String.fromEnvironment('BOOK_LENDING_API_URL');
      expect(
        url,
        'http://10.0.2.2:8138',
        reason: 'Never run against a live library',
      );
      app.main();
      Future<void> waitFor(Finder target) async {
        final deadline = DateTime.now().add(const Duration(seconds: 45));
        while (target.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(target, findsWidgets);
        await tester.pump(const Duration(milliseconds: 500));
      }

      await waitFor(find.text('دخول القارئ التجريبي'));
      await tester.tap(find.text('دخول القارئ التجريبي'));
      final buttons = find.byIcon(Icons.add_shopping_cart);
      await waitFor(buttons);
      final add = buttons.first;
      await tester.ensureVisible(add);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(add);
      await waitFor(find.text('عرض السلة'));
      await tester.tap(find.text('عرض السلة'));
      await waitFor(find.byType(Checkbox));
      // Send Android's system back event, independent of the localized AppBar tooltip.
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await waitFor(find.byIcon(Icons.logout));
      await tester.tap(find.byIcon(Icons.logout));
      await waitFor(find.text('دخول القارئ التجريبي'));
    },
  );
}
