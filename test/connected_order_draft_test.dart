import 'package:book_borrowing_app/connected_library.dart';
import 'package:book_borrowing_app/lending_api.dart';
import 'package:book_borrowing_app/orders/create_order_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _CatalogApi extends LendingApi {
  _CatalogApi() : super(Uri.parse('http://127.0.0.1:8000'));

  @override
  Future<void> requestCode(String phone) async {}

  @override
  Future<void> verifyCode(String phone, String code) async {}

  @override
  Future<List<Json>> books(String search, {required bool byCategory}) async => [
    {'id': 42, 'title': 'رحلة إلى القمر', 'quantity': 3, 'author': 'مؤلف'},
    {'id': 85, 'title': 'كتاب ثانٍ', 'quantity': 1, 'author': 'مؤلف'},
  ];
}

void main() {
  testWidgets('borrower draft uses catalog IDs and independent dates', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ConnectedLibrary(api: _CatalogApi())),
    );
    await tester.enterText(find.byType(TextFormField), '0900000000');
    await tester.tap(find.text('أرسل رمز الدخول'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '12345');
    await tester.tap(find.text('تحقّق وسجّل الدخول'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب جديد'));
    await tester.pumpAndSettle();

    final draft = tester.widget<CreateOrderScreen>(
      find.byType(CreateOrderScreen),
    );
    expect(draft.catalog.map((book) => book.id).toList(), [42, 85]);
    expect(find.text('إرسال الطلب'), findsOneWidget);
    await tester.tap(find.text('رحلة إلى القمر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حدد موعد إرجاع: رحلة إلى القمر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كتاب ثانٍ'));
    await tester.pumpAndSettle();

    expect(find.textContaining('موعد إرجاع رحلة إلى القمر:'), findsOneWidget);
    expect(find.text('حدد موعد إرجاع: كتاب ثانٍ'), findsOneWidget);
  });
}
