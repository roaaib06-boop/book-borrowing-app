import 'package:flutter/material.dart';

import 'lending_api.dart';
import 'orders/create_order_screen.dart';
import 'orders/connected_orders_source.dart';
import 'orders/orders_screens.dart';

class ConnectedLibrary extends StatefulWidget {
  const ConnectedLibrary({super.key, required this.api});
  final LendingApi api;

  @override
  State<ConnectedLibrary> createState() => _ConnectedLibraryState();
}

class _ConnectedLibraryState extends State<ConnectedLibrary> {
  bool _signedIn = false;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: _signedIn
        ? _LiveCatalog(
            api: widget.api,
            signedOut: () => setState(() => _signedIn = false),
          )
        : _AccountScreen(
            api: widget.api,
            signedIn: () => setState(() => _signedIn = true),
          ),
  );
}

String _errorText(Object error) {
  if (error is ApiFailure) {
    return switch (error.status) {
      401 => 'انتهت جلسة الدخول.',
      403 => 'هالعملية مو مسموحة لهالحساب.',
      422 => error.message ?? 'تحقّق من البيانات المدخلة.',
      502 => 'الخادم ما قدر يرسل رمز التحقق.',
      _ => 'الخادم ما قدر يكمل العملية.',
    };
  }
  return 'تعذّر الاتصال بالخادم أو قراءة الرد.';
}

class _AccountScreen extends StatefulWidget {
  const _AccountScreen({required this.api, required this.signedIn});
  final LendingApi api;
  final VoidCallback signedIn;

  @override
  State<_AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<_AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _registering = false;
  bool _awaitingCode = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_phone, _name, _password, _code]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final phone = _phone.text.trim();
      if (_awaitingCode) {
        await widget.api.verifyCode(phone, _code.text.trim());
        if (mounted) widget.signedIn();
        return;
      }
      if (_registering) {
        await widget.api.register(_name.text.trim(), phone, _password.text);
      } else {
        await widget.api.requestCode(phone);
      }
      if (mounted) setState(() => _awaitingCode = true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = _errorText(error);
          if (_registering && error is ApiFailure && error.status == 502) {
            _registering = false;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('مكتبة الاستعارة')),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              margin: const EdgeInsets.only(bottom: 24),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const Icon(Icons.menu_book_rounded, size: 32),
                title: Text(
                  _awaitingCode
                      ? 'التحقق من الرقم'
                      : _registering
                      ? 'حساب مستعير جديد'
                      : 'أهلًا في مكتبتك',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                subtitle: Text(
                  _awaitingCode
                      ? 'أدخل الرمز المرتبط برقمك.'
                      : 'استخدم رقم الموبايل للدخول ومتابعة استعاراتك.',
                ),
              ),
            ),
            if (_registering && !_awaitingCode) ...[
              _field(_name, 'الاسم'),
              _field(_password, 'كلمة المرور', password: true, min: 6),
            ],
            _field(
              _phone,
              'رقم الموبايل',
              keyboard: TextInputType.phone,
              enabled: !_awaitingCode && !_busy,
              min: 8,
            ),
            if (_awaitingCode)
              _field(_code, 'رمز التحقق', keyboard: TextInputType.number),
            if (_error != null) Text(_error!),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: Text(
                _busy
                    ? 'جارٍ التنفيذ…'
                    : _awaitingCode
                    ? 'تحقّق وسجّل الدخول'
                    : _registering
                    ? 'إنشاء حساب'
                    : 'أرسل رمز الدخول',
              ),
            ),
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      if (_awaitingCode) {
                        _awaitingCode = false;
                        _registering = false;
                        _code.clear();
                      } else {
                        _registering = !_registering;
                      }
                      _error = null;
                    }),
              child: Text(
                _awaitingCode
                    ? 'الرجوع إلى طلب رمز الدخول'
                    : _registering
                    ? 'عندي حساب'
                    : 'سجّل حسابًا جديدًا',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _field(
  TextEditingController controller,
  String label, {
  TextInputType? keyboard,
  bool enabled = true,
  bool password = false,
  int min = 1,
  String? Function(String?)? validator,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: TextFormField(
    controller: controller,
    enabled: enabled,
    keyboardType: keyboard,
    obscureText: password,
    textDirection:
        keyboard == TextInputType.phone || keyboard == TextInputType.number
        ? TextDirection.ltr
        : null,
    decoration: InputDecoration(
      labelText: label,
      border: const OutlineInputBorder(),
    ),
    validator:
        validator ??
        (value) =>
            (value?.trim().length ?? 0) < min ? 'تحقّق من $label.' : null,
  ),
);

class _LiveCatalog extends StatefulWidget {
  const _LiveCatalog({required this.api, required this.signedOut});
  final LendingApi api;
  final VoidCallback signedOut;

  @override
  State<_LiveCatalog> createState() => _LiveCatalogState();
}

class _LiveCatalogState extends State<_LiveCatalog> {
  final _search = TextEditingController();
  bool _byCategory = false;
  bool _loggingOut = false;
  late Future<List<Json>> _books;

  @override
  void initState() {
    super.initState();
    _books = widget.api.books('', byCategory: false);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {
    _books = widget.api.books(_search.text.trim(), byCategory: _byCategory);
  });

  Future<void> _logout() async {
    if (_loggingOut) return;
    setState(() => _loggingOut = true);
    try {
      await widget.api.logout();
      if (mounted) widget.signedOut();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_errorText(error))));
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.api.isOwner ? 'كتب المكتبة' : 'الكتب المتوفرة'),
      actions: [
        IconButton(
          tooltip: 'تسجيل الخروج',
          onPressed: _loggingOut ? null : _logout,
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    floatingActionButton: widget.api.isOwner
        ? FloatingActionButton.extended(
            onPressed: () async {
              final added = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => _LiveAddBook(api: widget.api),
                ),
              );
              if (mounted && added == true) {
                _search.clear();
                _refresh();
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('إضافة كتاب'),
          )
        : FloatingActionButton.extended(
            onPressed: () async {
              final id = await Navigator.of(context).push<int>(
                MaterialPageRoute<int>(
                  builder: (_) => _LiveOrderDraft(api: widget.api),
                ),
              );
              if (context.mounted && id != null) {
                _refresh();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('تم إنشاء الطلب رقم $id')),
                );
              }
            },
            icon: const Icon(Icons.add),
            label: const Text('طلب جديد'),
          ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: OutlinedButton.icon(
          onPressed: () async {
            final store = ConnectedOrdersSource(widget.api);
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => widget.api.isOwner
                    ? OwnerOrdersScreen(
                        store: store,
                        borrowerConfirmsReceipt: true,
                      )
                    : MyOrdersScreen(
                        source: store,
                        confirmReceipt: store.confirmReceipt,
                        createOrderPage: (_) =>
                            _LiveOrderDraft(api: widget.api),
                      ),
              ),
            );
            if (mounted) _refresh();
          },
          icon: const Icon(Icons.receipt_long),
          label: Text(widget.api.isOwner ? 'إدارة الطلبات' : 'طلباتي'),
        ),
      ),
    ),
    body: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: SearchBar(
            controller: _search,
            hintText: _byCategory ? 'اسم التصنيف' : 'اسم الكتاب',
            onSubmitted: (_) => _refresh(),
            trailing: [
              IconButton(
                tooltip: 'بحث',
                onPressed: _refresh,
                icon: const Icon(Icons.search),
              ),
            ],
          ),
        ),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('حسب اسم الكتاب'),
              selected: !_byCategory,
              onSelected: (_) {
                _byCategory = false;
                _refresh();
              },
            ),
            ChoiceChip(
              label: const Text('حسب التصنيف'),
              selected: _byCategory,
              onSelected: (_) {
                _byCategory = true;
                _refresh();
              },
            ),
          ],
        ),
        Expanded(
          child: _Load<List<Json>>(
            future: _books,
            retry: _refresh,
            show: (books) {
              if (books.isEmpty) {
                return const Center(child: Text('ما في كتب مطابقة.'));
              }
              final groups = <String, List<Json>>{};
              for (final book in books) {
                (groups[_category(book)] ??= []).add(book);
              }
              return ListView(
                padding: const EdgeInsets.only(bottom: 80),
                children: [
                  for (final group in groups.entries) ...[
                    ListTile(
                      title: Text(
                        group.key,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    for (final book in group.value)
                      ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.menu_book_outlined),
                        ),
                        title: Text(
                          book['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: const Icon(Icons.chevron_left),
                        subtitle: Text(book['author'] as String),
                        onTap: () => Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => _LiveBookDetails(
                              api: widget.api,
                              id: book['id'] as int,
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

String _category(Json book) =>
    (book['category'] as Json?)?['name'] as String? ?? 'بلا تصنيف';

class _LiveBookDetails extends StatefulWidget {
  const _LiveBookDetails({required this.api, required this.id});
  final LendingApi api;
  final int id;

  @override
  State<_LiveBookDetails> createState() => _LiveBookDetailsState();
}

class _LiveBookDetailsState extends State<_LiveBookDetails> {
  late Future<Json> _book;

  @override
  void initState() {
    super.initState();
    _book = widget.api.book(widget.id);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('تفاصيل الكتاب')),
      body: _Load<Json>(
        future: _book,
        retry: () => setState(() => _book = widget.api.book(widget.id)),
        show: (book) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              book['title'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text('التصنيف: ${_category(book)}'),
            Text('المؤلف: ${book['author']}'),
            Text('الكمية المتوفرة: ${book['quantity']}'),
            Text('السعر: ${book['price']}'),
            Text(book['description'] as String? ?? ''),
          ],
        ),
      ),
    ),
  );
}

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

class _LiveOrderDraft extends StatefulWidget {
  const _LiveOrderDraft({required this.api});

  final LendingApi api;

  @override
  State<_LiveOrderDraft> createState() => _LiveOrderDraftState();
}

class _LiveOrderDraftState extends State<_LiveOrderDraft> {
  late Future<List<Json>> _books;

  Future<List<Json>> _loadBooks() => widget.api.books('', byCategory: false);

  @override
  void initState() {
    super.initState();
    _books = _loadBooks();
  }

  @override
  Widget build(BuildContext context) => _Load<List<Json>>(
    future: _books,
    retry: () => setState(() => _books = _loadBooks()),
    pendingPageTitle: 'طلب استعارة جديد',
    show: (books) => CreateOrderScreen(
      submit: ConnectedOrdersSource(widget.api).submit,
      catalog: [
        for (final book in books)
          if ((book['quantity'] as int) > 0)
            (id: book['id'] as int, title: book['title'] as String),
      ],
    ),
  );
}

class _Load<T> extends StatelessWidget {
  const _Load({
    required this.future,
    required this.retry,
    required this.show,
    this.pendingPageTitle,
  });
  final Future<T> future;
  final VoidCallback retry;
  final Widget Function(T) show;
  final String? pendingPageTitle;

  Widget _pending(Widget child) {
    final title = pendingPageTitle;
    if (title == null) return child;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(title)),
        body: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return _pending(const Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError) {
        return _pending(
          Center(
            child: TextButton(
              onPressed: retry,
              child: Text('${_errorText(snapshot.error!)} إعادة المحاولة'),
            ),
          ),
        );
      }
      return show(snapshot.requireData);
    },
  );
}
