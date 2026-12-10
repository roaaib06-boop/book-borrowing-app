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
    textDirection: TextDirection.rtl,
    child: PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('إضافة كتاب')),
        body: _Load<List<Json>>(
          future: _categories,
          retry: () => setState(() => _categories = widget.api.categories()),
          show: (categories) {
            if (categories.isEmpty) {
              return const Center(
                child: Text('لازم يتوفّر تصنيف على الخادم قبل إضافة كتاب.'),
              );
            }
            return Form(
              key: _form,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _field(_title, 'اسم الكتاب'),
                    DropdownButtonFormField<int>(
                      decoration: const InputDecoration(labelText: 'التصنيف'),
                      items: [
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category['id'] as int,
                            child: Text(category['name'] as String),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => _categoryId = value,
                      validator: (value) =>
                          value == null ? 'اختار تصنيف.' : null,
                    ),
                    const SizedBox(height: 12),
                    _field(_author, 'اسم المؤلف'),
                    _field(
                      _quantity,
                      'الكمية المتوفرة',
                      keyboard: TextInputType.number,
                      validator: (value) =>
                          (int.tryParse(value?.trim() ?? '') ?? -1) < 0
                          ? 'أدخل كمية صحيحة.'
                          : null,
                    ),
                    _field(
                      _price,
                      'السعر',
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) {
                        final price = double.tryParse(value?.trim() ?? '');
                        return price == null || !price.isFinite || price < 0
                            ? 'أدخل سعرًا صالحًا.'
                            : null;
                      },
                    ),
                    _field(_description, 'وصف الكتاب'),
                    if (_error != null) Text(_error!),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'جارٍ الحفظ…' : 'حفظ الكتاب'),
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
