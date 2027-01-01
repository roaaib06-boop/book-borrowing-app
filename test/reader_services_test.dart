import 'package:book_borrowing_app/connected_library.dart';
import 'package:book_borrowing_app/lending_api.dart';
import 'package:book_borrowing_app/orders/connected_orders_source.dart';
import 'package:book_borrowing_app/orders/orders_screens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Library extends LendingApi {
  _Library() : super(Uri.parse('http://localhost:8137'));
  bool fails = true;
  @override
  Future<bool> restore() async => false;
  @override
  Future<List<Json>> books(String search, {required bool byCategory}) async {
    if (fails) throw const FormatException('offline');
    return [
      {
        'id': 12,
        'title': 'رحلة',
        'author': 'كاتب',
        'price': 200,
        'quantity': 2,
        'category': {'name': 'Novels', 'name_ar': 'روايات'},
      },
    ];
  }

  @override
  Future<List<Json>> orders() async => [
    {
      'id': 7,
      'status': 'received',
      'payment_status': 'paid',
      'items': [
        {
          'id': 1,
          'book_id': 12,
          'book_title': 'رحلة',
          'quantity': 1,
          'return_date': '2031-01-01',
          'returned_at': '2030-12-01',
        },
      ],
    },
  ];
}

void main() {
  testWidgets('guest retries without opening authenticated controls', (
    tester,
  ) async {
    final api = _Library();
    await tester.pumpWidget(MaterialApp(home: ConnectedLibrary(api: api)));
    await tester.pumpAndSettle();
    final guest = find.text('التصفح كزائر');
    await tester.scrollUntilVisible(
      guest,
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(guest);
    await tester.pumpAndSettle();
    final retry = find.textContaining('إعادة المحاولة');
    expect(retry, findsOneWidget);
    api.fails = false;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('روايات'), findsOneWidget);
    expect(find.byIcon(Icons.add_shopping_cart), findsNothing);
  });
  testWidgets(
    'borrower receipt shows paid and returned without management controls',
    (tester) async {
      final source = ConnectedOrdersSource(_Library());
      await tester.pumpWidget(
        MaterialApp(home: OrderDetailsScreen(orderId: 7, source: source)),
      );
      await tester.pumpAndSettle();
      expect(find.text('مدفوع'), findsOneWidget);
      expect(find.text('رحلة'), findsOneWidget);
      expect(find.byIcon(Icons.assignment_turned_in), findsOneWidget);
      expect(find.byIcon(Icons.more_time), findsNothing);
      expect(find.text('تعيين كغير مدفوع'), findsNothing);
    },
  );
}
