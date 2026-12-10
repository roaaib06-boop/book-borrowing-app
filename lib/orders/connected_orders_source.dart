import '../lending_api.dart';
import 'sample_orders.dart';

// [ORDERS] Convert Laravel responses to the models shared by the order screens.
class ConnectedOrdersSource implements ManagedOrdersSource {
  const ConnectedOrdersSource(this.api);
  final LendingApi api;

  @override
  Future<Map<int, BorrowingOrder>> fetchOrders() async => {
    for (final order in await api.orders()) order['id'] as int: _decode(order),
  };

  @override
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
          'quantity': 1,
          'return_date': book.returnDate,
        },
    ],
    address,
    payment,
  );

  // [RECEIPT] Laravel verifies ownership and the current delivery state.
  Future<void> confirmReceipt(int id) => api.setOrderStatus(id, 'received');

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

  BorrowingOrder _decode(Json order) => BorrowingOrder(
    switch (order['status']) {
      'pending' => OrderStatus.pending,
      'preparing' => OrderStatus.preparing,
      'sent' => OrderStatus.shipped,
      'received' => OrderStatus.received,
      _ => throw const FormatException('Unknown order status'),
    },
    [
      for (final item in (order['items'] as List).cast<Json>())
        BorrowedBook(
          (item['book'] as Json?)?['title'] as String? ??
              'كتاب رقم ${item['book_id']}',
          (item['return_date'] as String).split('T').first,
          catalogId: item['book_id'] as int,
        ),
    ],
    paid: order['payment_status'] == 'paid',
    location: order['delivery_address'] as String?,
    paymentMethod: order['payment_info'] as String?,
  );
}
