import 'package:book_borrowing_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'demo_navigation.dart';

void main() {
  testWidgets('requires a date for every book and shows the submitted order', (
    tester,
  ) async {
    await tester.pumpWidget(const MainApp(demo: true));
    await tester.pumpAndSettle();
    await openOrdersDemo(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب جديد'));
    await tester.pumpAndSettle();

    final firstBook = find.text('الأمير الصغير');
    final secondBook = find.text('حي بن يقظان');
    await tester.tap(firstBook);
    await tester.pumpAndSettle();
    await tester.tap(secondBook);
    await tester.pumpAndSettle();
    final submit = find.text('إرسال الطلب');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('اختر كتابًا وحدد موعد إرجاع لكل كتاب.'), findsOneWidget);

    for (final book in ['الأمير الصغير', 'حي بن يقظان']) {
      final date = find.text('حدد موعد إرجاع: $book');
      await tester.ensureVisible(date);
      await tester.tap(date);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }
    final location = find.byType(TextFormField);
    await tester.ensureVisible(location);
    await tester.enterText(location, 'عنوان تجريبي');
    final payment = find.text('طريقة الدفع (تجريبية)');
    await tester.ensureVisible(payment);
    await tester.tap(payment);
    await tester.pumpAndSettle();
    await tester.tap(find.text('عند الاستلام').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    await tester.tap(find.text('طلب رقم 103'));
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الطلب'), findsOneWidget);
    expect(firstBook, findsOneWidget);
    expect(secondBook, findsOneWidget);
  });
}
