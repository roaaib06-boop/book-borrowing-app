import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> openOrdersDemo(WidgetTester tester) async {
  await tester.tap(find.text('سجّل حسابًا جديدًا'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField), '0900000000');
  await tester.tap(find.widgetWithText(FilledButton, 'إنشاء حساب'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('طلباتي'));
  await tester.pumpAndSettle();
}
