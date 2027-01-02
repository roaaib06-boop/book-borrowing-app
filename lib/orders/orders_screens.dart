import '../language.dart';

import 'package:flutter/material.dart';

import 'sample_orders.dart';
import 'connected_orders_source.dart';

// [ORDERS] Borrower list and navigation to a specific order.
// [F2] قائمة طلباتي
class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({
    super.key,
    this.source = const SampleOrdersSource(),
    this.createOrderPage,
  });

  final OrdersSource source;
  final WidgetBuilder? createOrderPage;

  @override
  Widget build(BuildContext context) {
    return _OrdersPage<Map<int, BorrowingOrder>>(
      title: t('طلباتي', 'My orders'),
      createOrderPage: createOrderPage,
      load: source.fetchOrders,
      content: (orders, reload) {
        // [F2] قائمة الطلبات الفارغة
        if (orders.isEmpty) {
          return Center(
            child: Text(t('ما عندك طلبات استعارة بعد', 'No loans yet')),
          );
        }
        return ListView(
          // [F2] عرض رقم كل طلب وحالته
          children: [
            for (final entry in orders.entries)
              ListTile(
                title: Text(t('طلب رقم ${entry.key}', 'Order #${entry.key}')),
                subtitle: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _StatusPill(status: entry.value.status),
                ),
                trailing: const Icon(Icons.chevron_left),
                // [F2] فتح تفاصيل الطلب
                onTap: () async {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => OrderDetailsScreen(
                        orderId: entry.key,
                        source: source,
                      ),
                    ),
                  );
                  // [F2] تحديث القائمة بعد الرجوع
                  reload();
                },
              ),
          ],
        );
      },
    );
  }
}

// [RECEIPT] Borrowers view the status set by the library.
// [F2] متابعة حالة الطلب
class OrderDetailsScreen extends StatelessWidget {
  const OrderDetailsScreen({
    super.key,
    required this.orderId,
    required this.source,
  });

  final int orderId;
  final OrdersSource source;

  @override
  Widget build(BuildContext context) {
    return _OrdersPage<BorrowingOrder?>(
      title: t('تفاصيل الطلب', 'Order details'),
      // [F2] جلب الطلب برقمه
      load: () => source.fetchOrder(orderId),
      // [F2] الطلب غير موجود
      content: (order, reload) => order == null
          ? Center(child: Text(t('الطلب غير موجود', 'Order not found')))
          : ListView(
              children: [
                ListTile(
                  title: Text(t('طلب رقم $orderId', 'Order #$orderId')),
                  subtitle: Align(
                    // [F2] عرض حالة الطلب للمستعير
                    alignment: AlignmentDirectional.centerStart,
                    child: _StatusPill(status: order.status),
                  ),
                ),
                const Divider(),
                ListTile(
                  title: Text(
                    order.paid ? t('مدفوع', 'Paid') : t('غير مدفوع', 'Unpaid'),
                  ),
                  subtitle: Text(order.location ?? ''),
                  leading: const Icon(Icons.receipt_long),
                ),
                if(order.status==OrderStatus.shipped && source is ConnectedOrdersSource && !(source as ConnectedOrdersSource).api.isOwner)
                  Padding(padding:const EdgeInsets.all(16),child:FilledButton.icon(
                    icon:const Icon(Icons.inventory_2_outlined),
                    label:Text(t('تأكيد الاستلام','Confirm receipt')),
                    onPressed:()async{
                      final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(
                        title:Text(t('هل استلمت كل كتب هذا الطلب؟','Received every book in this order?')),
                        actions:[
                          TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('رجوع','Back'))),
                          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('تأكيد','Confirm'))),
                        ],
                      ));
                      if(ok!=true||!context.mounted)return;
                      try{
                        await (source as ConnectedOrdersSource).api.confirmReceipt(orderId);
                        reload();
                      }catch(_){
                        if(context.mounted){
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('راجع حالة الطلب وحاول مجدداً.','Refresh the order and retry.'))));
                          reload();
                        }
                      }
                    },
                  )),
                // [F2] موعد إرجاع كل كتاب
                for (final book in order.books)
                  ListTile(
                    trailing: book.returnedAt != null
                        ? Tooltip(
                            message: book.returnedAt!,
                            child: const Icon(Icons.assignment_turned_in),
                          )
                        : book.requested != null
                        ? Tooltip(
                            message: book.requested!,
                            child: const Icon(Icons.pending_actions),
                          )
                        : order.status == OrderStatus.received &&
                              source is ConnectedOrdersSource &&
                              book.itemId != null
                        ? IconButton(
                            icon: const Icon(Icons.more_time),
                            tooltip: t('طلب تمديد', 'Request extension'),
                            onPressed: () async {
                              final now = DateTime.now();
                              final due = DateTime.parse(
                                book.returnDate.split(' ').first,
                              );
                              final first = (due.isAfter(now) ? due : now).add(
                                const Duration(days: 1),
                              );
                              final date = await showDatePicker(
                                context: context,
                                firstDate: first,
                                initialDate: first,
                                lastDate: first.add(const Duration(days: 365)),
                              );
                              if (date == null || !context.mounted) return;
                              try {
                                await (source as ConnectedOrdersSource).api
                                    .extension(
                                      orderId,
                                      book.itemId!,
                                      date.toIso8601String().split('T').first,
                                    );
                                reload();
                              } catch (_) {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        t(
                                          'تعذّر طلب التمديد',
                                          'Could not request an extension',
                                        ),
                                      ),
                                    ),
                                  );
                                }
                              }
                            },
                          )
                        : null,
                    // [F2] اسم الكتاب المستعار
                    title: Text(
                      book.quantity > 1
                          ? '${book.title} × ${book.quantity}'
                          : book.title,
                    ),
                    subtitle: Text(
                      t(
                        'موعد الإرجاع: ${book.returnDate}',
                        'Due: ${book.returnDate}',
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}

// [F2] لون الحالة واسمها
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

// [F2] قالب شاشات الطلبات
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

  // [F2] إعادة تحميل الطلبات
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
      textDirection: readingDirection,
      child: FutureBuilder<T>(
        future: _request,
        builder: (context, snapshot) {
          final loading = snapshot.connectionState != ConnectionState.done;
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.title),
              actions: [
                IconButton(
                  tooltip: t('تحديث', 'Refresh'),
                  // [F2] زر التحديث اليدوي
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
                        SnackBar(
                          content: Text(
                            t('تم إنشاء الطلب رقم $id', 'Order #$id created'),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.add),
                    label: Text(t('طلب جديد', 'New order')),
                  ),
            body: switch (snapshot) {
              _ when loading => Center(child: CircularProgressIndicator()),
              // [F2] خطأ جلب الطلبات
              _ when snapshot.hasError => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(t('تعذّر جلب البيانات', 'Unable to load data')),
                    TextButton(
                      // [F2] إعادة المحاولة بعد الخطأ
                      onPressed: _reload,
                      child: Text(t('إعادة المحاولة', 'Retry')),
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
  const OwnerOrdersScreen({super.key, required this.store});

  final ManagedOrdersSource store;

  @override
  Widget build(BuildContext context) => _OrdersPage<Map<int, BorrowingOrder>>(
    title: t('إدارة الطلبات', 'Orders'),
    load: store.fetchOrders,
    content: (orders, reload) => orders.isEmpty
        ? Center(child: Text(t('ما في طلبات بعد.', 'No orders yet.')))
        : ListView(
            children: [
              for (final entry in orders.entries)
                ListTile(
                  title: Text(t('طلب رقم ${entry.key}', 'Order #${entry.key}')),
                  subtitle: Text(
                    '${entry.value.status.label} · ${entry.value.paid ? t('مدفوع', 'Paid') : t('غير مدفوع', 'Unpaid')}',
                  ),
                  onTap: () async {
                    await Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            _OwnerOrderDetails(id: entry.key, store: store),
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
  const _OwnerOrderDetails({required this.id, required this.store});

  final int id;
  final ManagedOrdersSource store;

  @override
  Widget build(BuildContext context) => _OrdersPage<BorrowingOrder?>(
    title: t('إدارة الطلب رقم $id', 'Manage order #$id'),
    load: () => store.fetchOrder(id),
    content: (order, reload) {
      if (order == null) {
        return Center(child: Text(t('الطلب غير موجود.', 'Order not found.')));
      }
      final next = switch (order.status) {
        OrderStatus.pending => OrderStatus.preparing,
        OrderStatus.preparing => OrderStatus.shipped,
        OrderStatus.shipped => OrderStatus.received,
        OrderStatus.received => null,
      };
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            t(
              'حالة الطلب: ${order.status.label}',
              'Status: ${order.status.label}',
            ),
          ),
          Text(order.paid ? t('مدفوع', 'Paid') : t('غير مدفوع', 'Unpaid')),
          if (order.location != null)
            Text(
              t(
                'عنوان التسليم: ${order.location}',
                'Address: ${order.location}',
              ),
            ),
          if (order.paymentMethod == 'cash')
            Text(t('الدفع عند الاستلام', 'Cash on delivery')),
          for (final book in order.books)
            ListTile(
              title: Text(
                book.quantity > 1
                    ? '${book.title} × ${book.quantity}'
                    : book.title,
              ),
              subtitle: Text(
                t(
                  'موعد الإرجاع: ${book.returnDate}',
                  'Due: ${book.returnDate}',
                ),
              ),
            ),
          _OrderAction(
            label: order.paid
                ? t('تعيين كغير مدفوع', 'Mark unpaid')
                : t('تعيين كمدفوع', 'Mark paid'),
            run: () => store.updateOrder(id, paid: !order.paid),
            reload: reload,
          ),
          if (next != null)
            _OrderAction(
              label: t(
                'تغيير الحالة إلى «${next.label}»',
                'Change to ${next.label}',
              ),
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
          SnackBar(
            content: Text(
              t(
                'تعذّر تحديث الطلب. جرّب مرة ثانية.',
                'Update failed. Try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: _busy ? null : _apply,
    child: Text(_busy ? t('جارٍ التحديث…', 'Updating…') : widget.label),
  );
}
