import 'package:book_borrowing_app/connected_library.dart';
import 'package:book_borrowing_app/lending_api.dart';
import 'package:book_borrowing_app/language.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _ShelfApi extends LendingApi {
  _ShelfApi() : super(Uri.parse('http://localhost'));
  bool saved = false;
  @override
  Future<void> requestCode(String phone) async {}
  @override
  Future<void> verifyCode(String phone, String code) async {}
  @override
  Future<List<Json>> books(String search, {required bool byCategory}) async => [
    for (int i = 1; i < 4; i++)
      {
        'id': i,
        'title': ['رحلة إلى القمر', 'سرّ الوادي', 'مدن بعيدة'][i - 1],
        'author': 'كاتب تجريبي',
        'category': {'name': 'روايات'},
        'quantity': 3,
      },
  ];
  @override
  Future<List<Json>> favorites() async =>
      saved ? [(await books('', byCategory: false)).first] : [];
  @override
  Future<void> favorite(int id, bool value) async {
    saved = value;
  }

  @override
  Future<Json> alerts() async => {'alerts': []};
  @override
  Future<Json> report(DateTimeRange range) async => {
    'orders': [
      {'status': 'sent', 'total': 1},
    ],
    'books': [
      {'title': 'رحلة إلى القمر', 'copies': 2},
    ],
  };
}

void main() {
  testWidgets('reader saves a title, filters the shelf and opens reports', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      english.value = false;
    });
    final api = _ShelfApi();
    await tester.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: english,
        builder: (_, en, child) =>
            MaterialApp(home: ConnectedLibrary(api: api)),
      ),
    );
    await tester.ensureVisible(find.text('الدخول برمز'));
    await tester.tap(find.text('الدخول برمز'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '0900000000');
    await tester.tap(find.text('أرسل رمز الدخول'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '12345');
    await tester.tap(find.text('تحقّق وسجّل الدخول'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pumpAndSettle();
    expect(api.saved, isTrue);
    await tester.tap(find.byIcon(Icons.favorite_border).last);
    await tester.pumpAndSettle();
    expect(find.text('سرّ الوادي'), findsNothing);
    expect(find.text('رحلة إلى القمر'), findsOneWidget);
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Cart'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Cart'))),
      TextDirection.ltr,
    );
    await tester.tap(find.byIcon(Icons.bar_chart));
    await tester.pumpAndSettle();
    expect(find.textContaining('Borrowed copies'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
