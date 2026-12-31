import 'dart:async';

import 'package:book_borrowing_app/main.dart';
import 'package:book_borrowing_app/orders/orders_screens.dart';
import 'package:book_borrowing_app/orders/sample_orders.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'demo_navigation.dart';

void main() {
  testWidgets('refreshes the list when returning from order details', (
    tester,
  ) async {
    final source = _TestOrdersSource();
    await tester.pumpWidget(MaterialApp(home: MyOrdersScreen(source: source)));
    source.request.complete({
      101: const BorrowingOrder(OrderStatus.preparing, []),
    });
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب رقم 101'));
    await tester.pumpAndSettle();

    final initialRequest = source.request;
    await tester.tap(find.byType(BackButton));
    await tester.pump();
    expect(source.request, isNot(same(initialRequest)));
    source.request.complete({
      101: const BorrowingOrder(OrderStatus.received, []),
    });
    await tester.pumpAndSettle();
    expect(find.text('مستلمة'), findsOneWidget);
    expect(find.text('قيد التحضير'), findsNothing);
  });

  testWidgets('loads, retries, and displays the latest order status', (
    tester,
  ) async {
    final source = _TestOrdersSource();
    await tester.pumpWidget(MaterialApp(home: MyOrdersScreen(source: source)));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    source.request.completeError(StateError('Fetch failed'));
    await tester.pumpAndSettle();
    expect(find.text('تعذّر جلب البيانات'), findsOneWidget);

    await tester.tap(find.text('إعادة المحاولة'));
    await tester.pump();
    source.request.complete({});
    await tester.pumpAndSettle();
    expect(find.text('ما عندك طلبات استعارة بعد'), findsOneWidget);

    await tester.tap(find.byTooltip('تحديث'));
    await tester.pump();
    source.request.complete({
      101: const BorrowingOrder(OrderStatus.shipped, []),
    });
    await tester.pumpAndSettle();
    expect(find.text('طلب رقم 101'), findsOneWidget);
    expect(find.text('تم الإرسال'), findsOneWidget);
  });

  testWidgets('opens each order with its own books and return dates', (
    tester,
  ) async {
    await tester.pumpWidget(const MainApp(demo: true));
    await tester.pumpAndSettle();
    await openOrdersDemo(tester);
    await tester.pumpAndSettle();

    expect(find.text('طلباتي'), findsOneWidget);
    expect(find.text('قيد التحضير'), findsOneWidget);
    expect(find.text('تم الإرسال'), findsOneWidget);

    await tester.tap(find.text('طلب رقم 101'));
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل الطلب'), findsOneWidget);
    expect(find.text('طلب رقم 101'), findsOneWidget);
    expect(find.text('قيد التحضير'), findsOneWidget);
    for (final (title, dueDate) in [
      ('الأمير الصغير', '2026-12-10'),
      ('حي بن يقظان', '2026-12-17'),
    ]) {
      final bookTile = find.ancestor(
        of: find.text(title),
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(
          of: bookTile,
          matching: find.text('موعد الإرجاع: $dueDate'),
        ),
        findsOneWidget,
      );
    }

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طلب رقم 102'));
    await tester.pumpAndSettle();

    expect(find.text('طلب رقم 102'), findsOneWidget);
    expect(find.text('تم الإرسال'), findsOneWidget);
    expect(find.text('رحلة إلى مركز الأرض'), findsOneWidget);
    expect(find.text('موعد الإرجاع: 2026-12-12'), findsOneWidget);
    expect(find.text('الأمير الصغير'), findsNothing);
  });
}

class _TestOrdersSource implements OrdersSource {
  late Completer<Map<int, BorrowingOrder>> request;

  @override
  Future<Map<int, BorrowingOrder>> fetchOrders() {
    request = Completer<Map<int, BorrowingOrder>>();
    return request.future;
  }

  @override
  Future<BorrowingOrder?> fetchOrder(int orderId) async => null;
}
