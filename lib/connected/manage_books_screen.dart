part of '../connected_library.dart';

// [BOOKS] Add a book using the categories provided by Laravel.
class _LiveAddBook extends StatefulWidget {
  const _LiveAddBook({required this.api});
  final LendingApi api;

  @override
  State<_LiveAddBook> createState() => _LiveAddBookState();
}

class _LiveAddBookState extends State<_LiveAddBook> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _description = TextEditingController();
  late Future<List<Json>> _categories;
  int? _categoryId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _categories = widget.api.categories();
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _author,
      _quantity,
      _price,
      _description,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.addBook({
        'title': _title.text.trim(),
        'author': _author.text.trim(),
        'category_id': _categoryId,
        'quantity': int.parse(_quantity.text.trim()),
        'price': double.parse(_price.text.trim()),
        'description': _description.text.trim(),
      });
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _errorText(error);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: readingDirection,
    child: PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: Text(t('إضافة كتاب', 'Add book'))),
        body: _Load<List<Json>>(
          future: _categories,
          retry: () => setState(() {
            _categories = widget.api.categories();
          }),
          show: (categories) {
            if (categories.isEmpty) {
              return Center(
                child: Text(
                  t(
                    'لازم يتوفّر تصنيف على الخادم قبل إضافة كتاب.',
                    'Create a category first.',
                  ),
                ),
              );
            }
            return Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(_title, t('اسم الكتاب', 'Book title')),
                    DropdownButtonFormField<int>(
                      decoration: InputDecoration(
                        labelText: t('التصنيف', 'Category'),
                      ),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category['id'] as int,
                            child: Text(
                              (category[english.value
                                          ? 'name_en'
                                          : 'name_ar'] ??
                                      category['name'])
                                  as String,
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => _categoryId = value,
                      validator: (value) => value == null
                          ? t('اختار تصنيف.', 'Select a category.')
                          : null,
                    ),
                    const SizedBox(height: 12),
                    _field(_author, t('اسم المؤلف', 'Author')),
                    _field(
                      _quantity,
                      t('الكمية المتوفرة', 'Available copies'),
                      keyboard: TextInputType.number,
                      validator: (value) =>
                          (int.tryParse(value?.trim() ?? '') ?? -1) < 0
                          ? t('أدخل كمية صحيحة.', 'Enter a valid quantity.')
                          : null,
                    ),
                    _field(
                      _price,
                      t('السعر', 'Price'),
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final price = double.tryParse(value?.trim() ?? '');
                        return price == null || !price.isFinite || price < 0
                            ? t('أدخل سعرًا صالحًا.', 'Enter a valid price.')
                            : null;
                      },
                    ),
                    _field(_description, t('وصف الكتاب', 'Description')),
                    if (_error != null) Text(_error!),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(
                        _saving
                            ? t('جارٍ الحفظ…', 'Saving…')
                            : t('حفظ الكتاب', 'Save book'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}
