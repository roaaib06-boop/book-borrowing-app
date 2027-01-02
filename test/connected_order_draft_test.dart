import 'package:book_borrowing_app/connected_library.dart';
import 'package:book_borrowing_app/lending_api.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _CatalogApi extends LendingApi {
  _CatalogApi() : super(Uri.parse('http://127.0.0.1:8137'));
  final titles = <Json>[
    {
      'id': 42,
      'title': 'رحلة إلى القمر',
      'quantity': 3,
      'price': 10,
      'author': 'كاتب',
    },
    {
      'id': 85,
      'title': 'كتاب ثانٍ',
      'quantity': 1,
      'price': 12,
      'author': 'كاتب',
    },
  ];
  final lines = <int, Json>{};
  List<Json> sent = [];
  @override
  Future<void> requestCode(String phone) async {}
  @override
  Future<void> verifyCode(String phone, String code) async {}
  @override
  Future<List<Json>> books(String search, {required bool byCategory}) async =>
      titles;
  @override
  Future<List<Json>> favorites() async => [];
  @override
  Future<Json> alerts() async => {'alerts': []};
  @override
  Future<List<Json>> cart() async => lines.values.toList();
  @override
  Future<void> updateCart(int id, int quantity, String date) async {
    if (quantity == 0) {
      lines.remove(id);
      return;
    }
    lines[id] = {
      'book_id': id,
      'quantity': quantity,
      'return_date': date,
      'book': titles.firstWhere((b) => b['id'] == id),
    };
  }

  @override
  Future<List<int>> checkout(List<Json> items, String address) async {
    sent = items;
    return [10];
  }
}

void main() {
  testWidgets(
    'borrower adds a title, changes quantity and reviews the server cart',
    (tester) async {
      tester.view.physicalSize = const Size(440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final api = _CatalogApi();
      await tester.pumpWidget(MaterialApp(home: ConnectedLibrary(api: api)));
      Future<void> tap(Finder f) async {
        await tester.ensureVisible(f);
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tester.ensureVisible(find.text('الدخول برمز'));
    await tester.tap(find.text('الدخول برمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '0900000000');
      await tap(find.text('أرسل رمز الدخول'));
      await tester.enterText(find.byType(TextFormField).last, '12345');
      await tap(find.text('تحقّق وسجّل الدخول'));
      await tap(find.text('إلى السلة').first);
      await tap(find.text('متابعة التصفح'));
      await tap(find.text('إلى السلة').last);
      await tap(find.text('عرض السلة'));
      expect(api.lines.keys.toList(), [42, 85]);
      await tap(find.byIcon(Icons.add_circle_outline).first);
      expect(api.lines[42]!['quantity'], 2);
      await tap(find.byType(Checkbox).last);
      await tap(find.text('مراجعة الطلب'));
      await tester.enterText(find.byType(TextField), 'دمشق');
      await tap(find.text('تأكيد الطلب'));
      expect(api.sent.single['quantity'], 2);
      expect(api.sent.single['book_id'], 42);
      expect(api.sent.single['return_date'], api.lines[42]!['return_date']);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
