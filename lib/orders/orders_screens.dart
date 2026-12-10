import 'package:flutter/material.dart';

import 'sample_orders.dart';

// [ORDERS] Borrower list and navigation to a specific order.
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({
    super.key,
    this.source = const SampleOrdersSource(),
    this.createOrderPage,
    this.confirmReceipt,
  });

  final OrdersSource source;
  final WidgetBuilder? createOrderPage;
  final Future<void> Function(int)? confirmReceipt;

  @override
  Widget build(BuildContext context) {
    return _OrdersPage<Map<int, BorrowingOrder>>(
      title: 'طلباتي',
      createOrderPage: createOrderPage,
      load: source.fetchOrders,
      content: (orders, reload) {
        if (orders.isEmpty) {
          return const Center(child: Text('ما عندك طلبات استعارة بعد'));
        }
        return ListView(
          children: [
            for (final entry in orders.entries)
              ListTile(
                title: Text('طلب رقم ${entry.key}'),
                subtitle: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _StatusPill(status: entry.value.status),
                ),
                trailing: const Icon(Icons.chevron_left),
                onTap: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => OrderDetailsScreen(
                        orderId: entry.key,
                        source: source,
                        confirmReceipt: confirmReceipt,
                      ),
                    ),
                  );
                  reload();
                },
              ),
          ],
        );
      },
    );
  }
}

// [RECEIPT] The borrower action is shown for a shipped order when enabled.
class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.source,
    this.confirmReceipt,
  });

  final int orderId;
  final Future<void> Function(int)? confirmReceipt;
  final OrdersSource source;

  @override
  Widget build(BuildContext context) {
    return _OrdersPage<BorrowingOrder?>(
      title: 'تفاصيل الطلب',
      load: () => source.fetchOrder(orderId),
      content: (order, reload) => order == null
          ? const Center(child: Text('الطلب غير موجود'))
          : ListView(
              children: [
                ListTile(
                  title: Text('طلب رقم $orderId'),
                  subtitle: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: _StatusPill(status: order.status),
                  ),
                ),
                if (confirmReceipt != null &&
                    order.status == OrderStatus.shipped)
                  _OrderAction(
                    label: 'تأكيد الاستلام',
                    run: () => confirmReceipt!(orderId),
                    reload: reload,
                  ),
                const Divider(),
                for (final book in order.books)
                  ListTile(
                    title: Text(book.title),
                    subtitle: Text('موعد الإرجاع: ${book.returnDate}'),
                  ),
              ],
            ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (status) {
      OrderStatus.pending || OrderStatus.preparing => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      OrderStatus.shipped => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OrderStatus.received => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status.label, style: TextStyle(color: foreground)),
    );
  }
}

class _OrdersPage<T> extends StatefulWidget {
  const _OrdersPage({
    required this.title,
    required this.load,
    required this.content,
    this.createOrderPage,
  });

  final String title;
  final WidgetBuilder? createOrderPage;
  final Future<T> Function() load;
  final Widget Function(T, VoidCallback reload) content;

  @override
  State<_OrdersPage<T>> createState() => _OrdersPageState<T>();
}

class _OrdersPageState<T> extends State<_OrdersPage<T>> {
  late Future<T> _request;

  @override
  void initState() {
    super.initState();
    _request = Future.sync(widget.load);
  }

  void _reload() {
    if (!mounted) return;

    final request = Future.sync(widget.load);
    setState(() {
      _request = request;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: FutureBuilder<T>(
        future: _request,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.title),
              actions: [
                IconButton(
                  tooltip: 'تحديث',
                  onPressed: loading ? null : _reload,
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            floatingActionButton: widget.createOrderPage == null
                ? null
                : FloatingActionButton.extended(
                    onPressed: () async {
                      final id = await Navigator.of(context).push<int>(
                        MaterialPageRoute<int>(
                          builder: widget.createOrderPage!,
                        ),
                      );
                      if (!context.mounted || id == null) return;
                      _reload();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تم إنشاء الطلب رقم $id')),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('طلب جديد'),
                  ),
            body: switch (snapshot) {
              _ when loading => const Center(
                child: CircularProgressIndicator(),
              ),
              _ when snapshot.hasError => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('تعذّر جلب البيانات'),
                    TextButton(
                      onPressed: _reload,
                      child: const Text('إعادة المحاولة'),
                    ),
                  ],
                ),
              ),
              _ => widget.content(snapshot.data as T, _reload),
            },
          );
        },
      ),
    );
  }
}

// [PAYMENT] Library staff manage fulfillment and payment from these screens.
class OwnerOrdersScreen extends StatelessWidget {
  const OwnerOrdersScreen({
    super.key,
    required this.store,
    this.borrowerConfirmsReceipt = false,
  });

  final bool borrowerConfirmsReceipt;

  final ManagedOrdersSource store;

  @override
  Widget build(BuildContext context) => _OrdersPage<Map<int, BorrowingOrder>>(
    title: 'إدارة الطلبات',
    load: store.fetchOrders,
    content: (orders, reload) => orders.isEmpty
        ? const Center(child: Text('ما في طلبات بعد.'))
        : ListView(
            children: [
              for (final entry in orders.entries)
                ListTile(
                  title: Text('طلب رقم ${entry.key}'),
                  subtitle: Text(
                    '${entry.value.status.label} · ${entry.value.paid ? 'مدفوع' : 'غير مدفوع'}',
                  ),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) => _OwnerOrderDetails(
                          id: entry.key,
                          store: store,
                          borrowerConfirmsReceipt: borrowerConfirmsReceipt,
                        ),
                      ),
                    );
                    if (context.mounted) reload();
                  },
                ),
            ],
          ),
  );
}

class _OwnerOrderDetails extends StatelessWidget {
  const _OwnerOrderDetails({
    required this.id,
    required this.store,
    required this.borrowerConfirmsReceipt,
  });

  final bool borrowerConfirmsReceipt;

  final int id;
  final ManagedOrdersSource store;

  @override
  Widget build(BuildContext context) => _OrdersPage<BorrowingOrder?>(
    title: 'إدارة الطلب رقم $id',
    load: () => store.fetchOrder(id),
    content: (order, reload) {
      if (order == null) return const Center(child: Text('الطلب غير موجود.'));
      final next = switch (order.status) {
        OrderStatus.pending => OrderStatus.preparing,
        OrderStatus.preparing => OrderStatus.shipped,
        OrderStatus.shipped =>
          borrowerConfirmsReceipt ? null : OrderStatus.received,
        OrderStatus.received => null,
      };
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('حالة الطلب: ${order.status.label}'),
          Text(order.paid ? 'مدفوع' : 'غير مدفوع'),
          if (order.location != null) Text('عنوان التسليم: ${order.location}'),
          if (order.paymentMethod == 'cash') const Text('الدفع عند الاستلام'),
          for (final book in order.books)
            ListTile(
              title: Text(book.title),
              subtitle: Text('موعد الإرجاع: ${book.returnDate}'),
            ),
          _OrderAction(
            label: order.paid ? 'تعيين كغير مدفوع' : 'تعيين كمدفوع',
            run: () => store.updateOrder(id, paid: !order.paid),
            reload: reload,
          ),
          if (next != null)
            _OrderAction(
              label: 'تغيير الحالة إلى «${next.label}»',
              run: () => store.updateOrder(id, status: next),
              reload: reload,
            ),
        ],
      );
    },
  );
}

class _OrderAction extends StatefulWidget {
  const _OrderAction({
    required this.label,
    required this.run,
    required this.reload,
  });

  final String label;
  final Future<void> Function() run;
  final VoidCallback reload;

  @override
  State<_OrderAction> createState() => _OrderActionState();
}

class _OrderActionState extends State<_OrderAction> {
  bool _busy = false;

  Future<void> _apply() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.run();
      if (mounted) widget.reload();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر تحديث الطلب. جرّب مرة ثانية.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: _busy ? null : _apply,
    child: Text(_busy ? 'جارٍ التحديث…' : widget.label),
  );
}
