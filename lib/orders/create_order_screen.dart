import '../language.dart';

import 'package:flutter/material.dart';

import 'sample_orders.dart';

typedef OrderBookOption = ({int id, String title});

class CreateOrderScreen extends StatefulWidget {
  const CreateOrderScreen({
    super.key,
    required this.submit,
    required this.catalog,
  });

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

  // [ORDERS] Require a return date per selected book before submitting delivery and payment data.
  Future<void> _send() async {
    final submit = widget.submit;
    if (_sending) return;
    final valid = _form.currentState!.validate();
    final hasDates =
        _books.isNotEmpty && _books.values.every((date) => date != null);
    setState(() {
      _error = hasDates
          ? null
          : t(
              'اختر كتابًا وحدد موعد إرجاع لكل كتاب.',
              'Choose a book and a date for each title.',
            );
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
        _error = t(
          'تعذّر إرسال الطلب. جرّب مرة ثانية.',
          'Could not submit. Try again.',
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: readingDirection,
      child: PopScope(
        canPop: !_sending,
        child: Scaffold(
          appBar: AppBar(title: Text(t('طلب استعارة جديد', 'New loan'))),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  t(
                    'اختر من الكتب المتوفرة وحدد موعد إرجاع لكل كتاب.',
                    'Choose available books and set a return date for each.',
                  ),
                ),
                if (widget.catalog.isEmpty)
                  Text(
                    t(
                      'ما في كتب متوفرة للاستعارة حاليًا.',
                      'No books available.',
                    ),
                  ),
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
                            ? t(
                                'حدد موعد إرجاع: ${book.title}',
                                'Set return date: ${book.title}',
                              )
                            : t(
                                'موعد إرجاع ${book.title}: ${_dateLabel(_books[book]!)}',
                                'Return ${book.title}: ${_dateLabel(_books[book]!)}',
                              ),
                      ),
                    ),
                ],
                TextFormField(
                  controller: _location,
                  enabled: !_sending,
                  decoration: InputDecoration(
                    labelText: t('الموقع أو عنوان التسليم', 'Delivery address'),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? t('أدخل موقع التسليم', 'Enter a delivery address')
                      : null,
                ),
                DropdownButtonFormField<String>(
                  decoration: InputDecoration(
                    labelText: t(
                      'طريقة الدفع (تجريبية)',
                      'Payment method (demo)',
                    ),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'cash',
                      child: Text(t('عند الاستلام', 'Cash on delivery')),
                    ),
                  ],
                  onChanged: _sending ? null : (value) => _payment = value,
                  validator: (value) => value == null
                      ? t('اختر طريقة الدفع', 'Select payment method')
                      : null,
                ),
                if (_error != null)
                  Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _sending || widget.catalog.isEmpty ? null : _send,
                  child: Text(
                    _sending
                        ? t('جارٍ الإرسال…', 'Submitting…')
                        : t('إرسال الطلب', 'Submit order'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
