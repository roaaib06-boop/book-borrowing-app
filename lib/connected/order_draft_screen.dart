part of '../connected_library.dart';

// [CART] Keep stock validation and per-book return dates on the same API as the laptop.
String _day(DateTime date) => date.toIso8601String().split('T').first;
int _cents(Json book) =>
    ((double.tryParse(book['price'].toString()) ?? 0) * 100).round();

class _AddToCart extends StatefulWidget {
  const _AddToCart(this.api, this.book);
  final LendingApi api;
  final Json book;
  @override
  State<_AddToCart> createState() => _AddToCartState();
}

class _AddToCartState extends State<_AddToCart> {
  bool busy = false;
  Future<void> add() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final id = widget.book['id'] as int;
      final rows = await widget.api.cart();
      final exists = rows.any((i) => i['book_id'] == id);
      if (!exists) {
        await widget.api.updateCart(
          id,
          1,
          _day(DateTime.now().add(const Duration(days: 14))),
        );
      }
      if (!mounted) return;
      final open = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        useSafeArea: true,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  leading: const Icon(Icons.check_circle, color: olive),
                  title: Text(
                    exists
                        ? t('الكتاب في سلّتك', 'Already in your cart')
                        : t('أُضيف إلى السلة', 'Added to cart'),
                  ),
                  subtitle: Text(widget.book['title'].toString()),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(t('عرض السلة', 'View cart')),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(t('متابعة التصفح', 'Keep browsing')),
                ),
              ],
            ),
          ),
        ),
      );
      if (!mounted || open != true) return;
      await _openCart(context, widget.api);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_errorText(error))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FilledButton.tonalIcon(
    onPressed: busy || (widget.book['quantity'] as int) <= 0 ? null : add,
    icon: Icon(busy ? Icons.hourglass_top : Icons.add_shopping_cart, size: 18),
    label: Text(t('إلى السلة', 'Add to cart')),
    style: FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 6),
    ),
  );
}

Future<void> _openCart(BuildContext context, LendingApi api) async {
  final receipt = await Navigator.push<String>(
    context,
    MaterialPageRoute(builder: (_) => _LiveOrderDraft(api: api)),
  );
  if (context.mounted && receipt != null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(t('تم إرسال الطلب $receipt', 'Order placed $receipt')),
      ),
    );
  }
}

class _LiveOrderDraft extends StatefulWidget {
  const _LiveOrderDraft({required this.api});
  final LendingApi api;
  @override
  State<_LiveOrderDraft> createState() => _LiveOrderDraftState();
}

class _LiveOrderDraftState extends State<_LiveOrderDraft> {
  late final address = TextEditingController(
    text: widget.api.profile['address'] as String?,
  );
  final skipped = <int>{};
  late Future<List<Json>> rows = widget.api.cart();
  bool busy = false, review = false;
  String? error;
  @override
  void dispose() {
    address.dispose();
    super.dispose();
  }

  void reload() => setState(() {
    review = false;
    rows = widget.api.cart();
  });
  Future<void> perform(Future<void> Function() task) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await task();
    } catch (e) {
      if (mounted) {
        error = _errorText(e);
        reload();
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> change(Json row, int qty, String date) => perform(() async {
    await widget.api.updateCart(row['book_id'], qty, date);
    if (mounted) reload();
  });
  Future<void> dateFor(Json row) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final old = DateTime.parse(row['return_date']);
    final next = await showDatePicker(
      context: context,
      firstDate: today,
      initialDate: old.isBefore(today) ? today : old,
      lastDate: DateTime((old.year > today.year ? old.year : today.year) + 2),
    );
    if (next != null && mounted) await change(row, row['quantity'], _day(next));
  }

  Future<void> submit(List<Json> chosen) => perform(() async {
    if (address.text.trim().isEmpty) {
      error = t('أدخل عنوان التسليم', 'Enter a delivery address');
      return;
    }
    final ids = await widget.api.checkout([
      for (final i in chosen)
        {
          'book_id': i['book_id'],
          'return_date': i['return_date'],
          'quantity': i['quantity'],
          'unit_price': i['book']['price'],
        },
    ], address.text.trim());
    if (mounted) Navigator.pop(context, ids.map((n) => '#$n').join(' · '));
  });
  Widget item(Json row) {
    final book = row['book'] as Json;
    final id = row['book_id'] as int,
        qty = row['quantity'] as int,
        stock = book['quantity'] as int;
    final date = row['return_date'] as String;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                if (!review)
                  Checkbox(
                    value: !skipped.contains(id),
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            if (v == true) {
                              skipped.remove(id);
                            } else {
                              skipped.add(id);
                            }
                          }),
                  ),
                BookCover(id, width: 46),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book['title'], style: editorial(18)),
                      Text('$qty × ${book['price']} ${t('ل.س', 'SYP')}'),
                      if (qty > stock)
                        Text(
                          t('المتاح $stock', 'Available $stock'),
                          style: const TextStyle(color: Colors.red),
                        ),
                    ],
                  ),
                ),
                if (!review)
                  IconButton(
                    tooltip: t('إزالة', 'Remove'),
                    onPressed: busy ? null : () => change(row, 0, date),
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!review) ...[
                  IconButton(
                    onPressed: busy || qty <= 1
                        ? null
                        : () => change(row, qty - 1, date),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text('$qty'),
                  IconButton(
                    onPressed: busy || qty >= stock
                        ? null
                        : () => change(row, qty + 1, date),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
                TextButton.icon(
                  onPressed: busy || review ? null : () => dateFor(row),
                  icon: const Icon(Icons.event),
                  label: Text(t('الإرجاع $date', 'Due $date')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: Scaffold(
      appBar: AppBar(
        title: Text(
          review
              ? t('مراجعة الطلب', 'Review order')
              : t('سلّة الاستعارة', 'Borrowing cart'),
        ),
      ),
      body: _Load<List<Json>>(
        future: rows,
        retry: reload,
        show: (items) {
          if (items.isEmpty) {
            return Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  t('السلة فارغة · تصفّح الكتب', 'Your cart is empty · Browse'),
                ),
              ),
            );
          }
          final chosen = items
              .where((i) => !skipped.contains(i['book_id']))
              .toList();
          final amount =
              (chosen.fold<int>(
                        0,
                        (n, i) =>
                            n + _cents(i['book']) * (i['quantity'] as int),
                      ) /
                      100)
                  .toStringAsFixed(2);
          final allowed =
              chosen.isNotEmpty &&
              chosen.every(
                (i) =>
                    i['quantity'] <= i['book']['quantity'] &&
                    (i['return_date'] as String).compareTo(
                          _day(DateTime.now()),
                        ) >=
                        0,
              );
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (busy) const LinearProgressIndicator(),
                for (final row in review ? chosen : items) item(row),
                if (review) ...[
                  TextField(
                    controller: address,
                    maxLength: 500,
                    decoration: InputDecoration(
                      labelText: t('عنوان التسليم', 'Delivery address'),
                    ),
                  ),
                  Text(t('الدفع نقداً عند الاستلام', 'Cash on delivery')),
                  if (chosen.map((i) => i['book']['owner_id']).toSet().length >
                      1)
                    Text(
                      t('طلب منفصل لكل مكتبة', 'A separate order per library'),
                    ),
                ],
                if (error != null)
                  Text(
                    error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Text(
                    t('الإجمالي $amount ل.س', 'Total $amount SYP'),
                    style: editorial(20),
                  ),
                ),
                FilledButton(
                  onPressed: busy || !allowed
                      ? null
                      : () => review
                            ? submit(chosen)
                            : setState(() => review = true),
                  child: Text(
                    review
                        ? t('تأكيد الطلب', 'Place order')
                        : t('مراجعة الطلب', 'Review order'),
                  ),
                ),
                if (review)
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => setState(() => review = false),
                    child: Text(t('تعديل السلة', 'Edit cart')),
                  ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _PasswordScreen extends StatefulWidget {
  const _PasswordScreen(this.api);
  final LendingApi api;
  @override
  State<_PasswordScreen> createState() => _PasswordScreenState();
}

class _PasswordScreenState extends State<_PasswordScreen> {
  final form = GlobalKey<FormState>();
  final current = TextEditingController(),
      password = TextEditingController(),
      repeat = TextEditingController();
  bool busy = false;
  String? error;
  @override
  void dispose() {
    current.dispose();
    password.dispose();
    repeat.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await widget.api.changePassword(current.text, password.text, repeat.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t('تم حفظ كلمة المرور', 'Password saved'))),
      );
      Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          busy = false;
          error = _errorText(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t('كلمة المرور', 'Password'))),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (!widget.api.needsPassword)
            _field(
              current,
              t('كلمة المرور الحالية', 'Current password'),
              password: true,
            ),
          _field(
            password,
            t('كلمة المرور الجديدة', 'New password'),
            password: true,
            min: 8,
          ),
          _field(
            repeat,
            t('تأكيد كلمة المرور', 'Confirm password'),
            password: true,
            validator: (v) => v == password.text
                ? null
                : t('الكلمتان غير متطابقتين', 'Passwords differ'),
          ),
          if (error != null) Text(error!),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(t('حفظ', 'Save')),
          ),
        ],
      ),
    ),
  );
}
