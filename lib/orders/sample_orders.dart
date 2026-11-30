enum OrderStatus {
  pending('بانتظار التحضير'),
  preparing('قيد التحضير'),
  shipped('تم الإرسال'),
  received('مستلمة');

  const OrderStatus(this.label);

  final String label;
}

class BorrowedBook {
  const BorrowedBook(this.title, this.returnDate, {this.catalogId});

  final int? catalogId;

  final String title;
  final String returnDate;
}

class BorrowingOrder {
  const BorrowingOrder(
    this.status,
    this.books, {
    this.paid = false,
    this.location,
    this.paymentMethod,
  });

  final bool paid;
  final String? location;
  final String? paymentMethod;

  final OrderStatus status;
  final List<BorrowedBook> books;
}

// Temporary local data until the team agrees on the server response format.
const _sampleOrders = <int, BorrowingOrder>{
  101: BorrowingOrder(OrderStatus.preparing, [
    BorrowedBook('الأمير الصغير', '2026-12-10'),
    BorrowedBook('حي بن يقظان', '2026-12-17'),
  ]),
  102: BorrowingOrder(OrderStatus.shipped, [
    BorrowedBook('رحلة إلى مركز الأرض', '2026-12-12'),
  ]),
};

abstract interface class OrdersSource {
  Future<Map<int, BorrowingOrder>> fetchOrders();
  Future<BorrowingOrder?> fetchOrder(int orderId);
}

abstract interface class ManagedOrdersSource implements OrdersSource {
  Future<void> updateOrder(int id, {OrderStatus? status, bool? paid});
}

class SampleOrdersSource implements OrdersSource {
  const SampleOrdersSource();

  @override
  Future<Map<int, BorrowingOrder>> fetchOrders() async => _sampleOrders;

  @override
  Future<BorrowingOrder?> fetchOrder(int orderId) async =>
      _sampleOrders[orderId];
}

// The demo stores orders for the current app session.
class DemoOrderStore implements ManagedOrdersSource {
  final _orders = Map<int, BorrowingOrder>.of(_sampleOrders);
  int _nextId = _sampleOrders.keys.reduce((a, b) => a > b ? a : b) + 1;

  @override
  Future<Map<int, BorrowingOrder>> fetchOrders() async =>
      Map.unmodifiable(_orders);

  @override
  Future<BorrowingOrder?> fetchOrder(int orderId) async => _orders[orderId];

  Future<int> submit(
    List<BorrowedBook> books,
    String location,
    String paymentMethod,
  ) async {
    if (books.isEmpty || location.trim().isEmpty || paymentMethod != 'cash') {
      throw ArgumentError('Incomplete demo order');
    }
    final id = _nextId++;
    _orders[id] = BorrowingOrder(
      OrderStatus.preparing,
      List.unmodifiable(books),
      location: location,
      paymentMethod: paymentMethod,
    );
    return id;
  }

  @override
  Future<void> updateOrder(int id, {OrderStatus? status, bool? paid}) async {
    final order = _orders[id];
    if (order == null) throw StateError('Order not found');
    final current = order.status;
    if (status != null &&
        status != current &&
        status.index != current.index + 1) {
      throw StateError('Invalid order transition');
    }
    _orders[id] = BorrowingOrder(
      status ?? current,
      order.books,
      paid: paid ?? order.paid,
      location: order.location,
      paymentMethod: order.paymentMethod,
    );
  }

  Future<void> confirmReceipt(int id) async {
    if (_orders[id]?.status != OrderStatus.shipped) {
      throw StateError('Order not shipped');
    }
    await updateOrder(id, status: OrderStatus.received);
  }
}
