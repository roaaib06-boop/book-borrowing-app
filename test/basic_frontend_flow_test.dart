import 'package:book_borrowing_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'demo_navigation.dart';

void main() {
  testWidgets(
    'searches books as either role and follows owner and borrower updates',
    (tester) async {
      await tester.pumpWidget(const MainApp(demo: true));
      await tester.tap(find.text('تجربة واجهة صاحب المكتبة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'خيال علمي');
      await tester.pumpAndSettle();
      expect(find.text('الأمير الصغير'), findsNothing);
      await tester.tap(find.text('رحلة إلى مركز الأرض'));
      await tester.pumpAndSettle();
      expect(find.text('المؤلف: جول فيرن'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('إدارة الطلبات'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('طلب رقم 101'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تعيين كمدفوع'));
      await tester.pumpAndSettle();
      expect(find.text('مدفوع'), findsOneWidget);
      await tester.tap(find.text('تغيير الحالة إلى «تم الإرسال»'));
      await tester.pumpAndSettle();
      expect(find.text('حالة الطلب: تم الإرسال'), findsOneWidget);
      await tester.tap(find.text('تغيير الحالة إلى «مستلمة»'));
      await tester.pumpAndSettle();
      expect(find.text('حالة الطلب: مستلمة'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }

      await openOrdersDemo(tester);
      await tester.tap(find.text('طلب رقم 101'));
      await tester.pumpAndSettle();
      expect(find.text('مستلمة'), findsOneWidget);
      expect(find.text('تأكيد الاستلام'), findsNothing);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
      }
      await tester.enterText(find.byType(TextField), 'الأمير الصغير');
      await tester.pumpAndSettle();
      expect(find.text('رحلة إلى مركز الأرض'), findsNothing);
      await tester.tap(find.widgetWithText(ListTile, 'الأمير الصغير'));
      await tester.pumpAndSettle();
      expect(find.text('تفاصيل الكتاب'), findsOneWidget);
      expect(find.text('التصنيف: أدب'), findsOneWidget);
    },
  );
}
