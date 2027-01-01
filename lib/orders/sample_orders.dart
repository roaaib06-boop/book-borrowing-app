import '../language.dart';

// [F2] حالات الطلب
enum OrderStatus {
  pending('بانتظار التحضير'),
  preparing('قيد التحضير'),
  shipped('تم الإرسال'),
  received('مستلمة');

  const OrderStatus(this._arabic);

  String get label => english.value
      ? ['Pending', 'Preparing', 'Sent', 'Received'][index]
      : _arabic;
  final String _arabic;
}

// [F2] بيانات الكتاب المستعار
class BorrowedBook {
  const BorrowedBook(
    this.title,
    this.returnDate, {
    this.catalogId,
    this.itemId,
    this.returnedAt,
    this.requested,
    this.quantity = 1,
  });

  final int? itemId;
  final String? returnedAt, requested;
  final int? catalogId;
  final int quantity;

  final String title;
  final String returnDate;
}

// [F2] بيانات طلب الاستعارة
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
// [F2] طلبات تجريبية محلية
const _sampleOrders = <int, BorrowingOrder>{
  101: BorrowingOrder(OrderStatus.preparing, [
    BorrowedBook('الأمير الصغير', '2026-12-10'),
    BorrowedBook('حي بن يقظان', '2026-12-17'),
  ]),
  102: BorrowingOrder(OrderStatus.shipped, [
    BorrowedBook('رحلة إلى مركز الأرض', '2026-12-12'),
  ]),
};

// [F2] مصدر قراءة الطلبات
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
}
