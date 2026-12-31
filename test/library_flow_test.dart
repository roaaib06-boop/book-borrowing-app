import 'package:book_borrowing_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('adds a book, registers, logs out and logs back in', (
    tester,
  ) async {
    await tester.pumpWidget(const MainApp(demo: true));
    await tester.tap(find.text('تجربة واجهة صاحب المكتبة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إضافة كتاب'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.ensureVisible(find.text('حفظ الكتاب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ الكتاب'));
    await tester.pumpAndSettle();
    expect(find.text('هالحقل مطلوب.'), findsNWidgets(6));
    final values = [
      'كتاب تجريبي',
      'علوم',
      'مؤلف تجريبي',
      '2',
      '12.5',
      'وصف تجريبي',
    ];
    for (var i = 0; i < values.length; i++) {
      await tester.ensureVisible(fields.at(i));
      await tester.enterText(fields.at(i), values[i]);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ الكتاب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ الكتاب'));
    await tester.pumpAndSettle();
    expect(find.text('كتاب تجريبي'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('سجّل حسابًا جديدًا'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '٠٩٠٠٠٠٠٠٠٠');
    await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
    await tester.pumpAndSettle();
    expect(find.text('الكتب المتوفرة'), findsOneWidget);
    expect(find.text('علوم'), findsOneWidget);
    expect(find.text('كتاب تجريبي'), findsOneWidget);
    await tester.tap(find.byTooltip('تسجيل الخروج'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '0900000000');
    await tester.tap(find.widgetWithText(FilledButton, 'تسجيل الدخول'));
    await tester.pumpAndSettle();
    expect(find.text('الكتب المتوفرة'), findsOneWidget);
  });
}
