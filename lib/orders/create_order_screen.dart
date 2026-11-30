import 'package:flutter/material.dart';

import 'sample_orders.dart';

typedef OrderBookOption = ({int id, String title});

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({
    super.key,
    required this.submit,
    required this.catalog,
  }) : collectDelivery = true;

  CreateOrderScreen.connected({
    super.key,
    required this.catalog,
    required Future<int> Function(List<BorrowedBook>) submitBooks,
  }) : collectDelivery = false,
       submit = ((books, _, _) => submitBooks(books));

  final bool collectDelivery;

  final List<OrderBookOption> catalog;
  final Future<int> Function(List<BorrowedBook>, String, String) submit;

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final _form = GlobalKey<FormState>();
  final _location = TextEditingController();
  final _books = <OrderBookOption, DateTime?>{};
  String? _payment;
  String? _error;
  bool _sending = false;

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  Future<void> _pickDate(OrderBookOption book) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _books[book] ?? today,
      firstDate: today,
      lastDate: DateTime(2100),
    );
    if (mounted && date != null) setState(() => _books[book] = date);
  }

  String _dateLabel(DateTime date) => date.toIso8601String().split('T').first;

  Future<void> _send() async {
    final submit = widget.submit;
    if (_sending) return;
    final valid = _form.currentState!.validate();
    final hasDates =
        _books.isNotEmpty && _books.values.every((date) => date != null);
    setState(() {
      _error = hasDates ? null : 'اختر كتابًا وحدد موعد إرجاع لكل كتاب.';
      _sending = valid && hasDates;
    });
    if (!_sending) return;

    try {
      final books = [
        for (final entry in _books.entries)
          BorrowedBook(
            entry.key.title,
            _dateLabel(entry.value!),
            catalogId: entry.key.id,
          ),
      ];
      final id = await submit(books, _location.text.trim(), _payment ?? '');
      if (mounted) Navigator.pop(context, id);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'تعذّر إرسال الطلب. جرّب مرة ثانية.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: PopScope(
        canPop: !_sending,
        child: Scaffold(
          appBar: AppBar(title: const Text('طلب استعارة جديد')),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('اختر من الكتب المتوفرة وحدد موعد إرجاع لكل كتاب.'),
                if (widget.catalog.isEmpty)
                  const Text('ما في كتب متوفرة للاستعارة حاليًا.'),
                for (final book in widget.catalog) ...[
                  CheckboxListTile(
                    title: Text(book.title),
                    value: _books.containsKey(book),
                    onChanged: _sending
                        ? null
                        : (checked) {
                            setState(() {
                              if (checked == true) {
                                _books[book] = null;
                              } else {
                                _books.remove(book);
                              }
                            });
                          },
                  ),
                  if (_books.containsKey(book))
                    TextButton(
                      onPressed: _sending ? null : () => _pickDate(book),
                      child: Text(
                        _books[book] == null
                            ? 'حدد موعد إرجاع: ${book.title}'
                            : 'موعد إرجاع ${book.title}: ${_dateLabel(_books[book]!)}',
                      ),
                    ),
                ],
                if (!widget.collectDelivery)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      'الخادم الحالي يحفظ الكتب ومواعيدها. عنوان التسليم وطريقة الدفع قيد التجهيز.',
                    ),
                  )
                else ...[
                  TextFormField(
                    controller: _location,
                    enabled: !_sending,
                    decoration: const InputDecoration(
                      labelText: 'الموقع أو عنوان التسليم',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'أدخل موقع التسليم'
                        : null,
                  ),
                  DropdownButtonFormField<String>(
                    decoration: const InputDecoration(
                      labelText: 'طريقة الدفع (تجريبية)',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'cash',
                        child: Text('عند الاستلام'),
                      ),
                    ],
                    onChanged: _sending ? null : (value) => _payment = value,
                    validator: (value) =>
                        value == null ? 'اختر طريقة الدفع' : null,
                  ),
                  if (_error != null)
                    Text(
                      _error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _sending || widget.catalog.isEmpty ? null : _send,
                  child: Text(_sending ? 'جارٍ الإرسال…' : 'إرسال الطلب'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
