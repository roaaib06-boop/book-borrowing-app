import '../language.dart';
import '../lending_api.dart';
import 'sample_orders.dart';

// [ORDERS] Convert Laravel responses to the models shared by the order screens.
class ConnectedOrdersSource implements ManagedOrdersSource {
  const ConnectedOrdersSource(this.api);
  final LendingApi api;

  @override
  // [F2] فهرسة الطلبات بأرقامها
  Future<Map<int, BorrowingOrder>> fetchOrders() async => {
    for (final order in await api.orders()) order['id'] as int: _decode(order),
  };

  @override
  // [F2] اختيار الطلب من القائمة
  Future<BorrowingOrder?> fetchOrder(int orderId) async =>
      (await fetchOrders())[orderId];

  Future<int> submit(
    List<BorrowedBook> books,
    String address,
    String payment,
  ) => api.submitOrder(
    [
      for (final book in books)
        {
          'book_id': book.catalogId ?? (throw StateError('Missing catalog ID')),
          'quantity': book.quantity,
          'return_date': book.returnDate,
        },
    ],
    address,
    payment,
  );

  @override
  Future<void> updateOrder(int id, {OrderStatus? status, bool? paid}) async {
    if (status != null) {
      await api.setOrderStatus(id, switch (status) {
        OrderStatus.pending => 'pending',
        OrderStatus.preparing => 'preparing',
        OrderStatus.shipped => 'sent',
        OrderStatus.received => 'received',
      });
    }
    if (paid != null) await api.setPaymentStatus(id, paid);
  }

  // [F2] تحويل بيانات الطلب وحالته
  BorrowingOrder _decode(Json order) => BorrowingOrder(
    switch (order['status']) {
      'pending' => OrderStatus.pending,
      'preparing' => OrderStatus.preparing,
      'sent' => OrderStatus.shipped,
      'received' => OrderStatus.received,
      _ => throw const FormatException('Unknown order status'),
    },
    [
      // [F2] قراءة مواعيد الإرجاع
      for (final item in (order['items'] as List).cast<Json>())
        BorrowedBook(
          item['book_title'] as String? ??
              (item['book'] as Json?)?['title'] as String? ??
              t('كتاب رقم ${item['book_id']}', 'Book #${item['book_id']}'),
          (item['return_date'] as String).split('T').first,
          catalogId: item['book_id'] as int,
          itemId: item['id'] as int?,
          returnedAt: item['returned_at'] as String?,
          requested: item['extension_requested'] as String?,
          quantity: item['quantity'] as int? ?? 1,
        ),
    ],
    // [F2] قراءة حالة الدفع
    paid: order['payment_status'] == 'paid',
    // [F2] قراءة عنوان التسليم وطريقة الدفع
    location: order['delivery_address'] as String?,
    paymentMethod: order['payment_info'] as String?,
  );
}
