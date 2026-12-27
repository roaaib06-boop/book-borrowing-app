import 'library_style.dart';

import 'package:flutter/material.dart';

import 'catalog_api.dart';
import 'orders/create_order_screen.dart';

class LibraryHome extends StatefulWidget {
  const LibraryHome({
    super.key,
    required this.ordersPage,
    required this.ownerOrdersPage,
  });

  final Widget Function(BuildContext, List<OrderBookOption>) ordersPage;
  final WidgetBuilder ownerOrdersPage;

  @override
  State<LibraryHome> createState() => _LibraryHomeState();
}

enum _View { login, register, catalog, owner }

class _LibraryHomeState extends State<LibraryHome> {
  final _registeredPhones = <String>{};
  final _books = <_Book>[
    const _Book(
      'الأمير الصغير',
      'أدب',
      'أنطوان دو سانت إكزوبيري',
      3,
      10,
      'رواية قصيرة.',
    ),
    const _Book('حي بن يقظان', 'أدب', 'ابن طفيل', 2, 8, 'قصة فلسفية.'),
    const _Book(
      'رحلة إلى مركز الأرض',
      'خيال علمي',
      'جول فيرن',
      2,
      12,
      'مغامرة خيالية.',
    ),
  ];
  _View _view = _View.login;

  void _show(_View view) => setState(() => _view = view);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: switch (_view) {
        _View.login || _View.register => _PhoneScreen(
          key: ValueKey(_view),
          registering: _view == _View.register,
          onSubmit: (phone) {
            if (_view == _View.register) {
              if (!_registeredPhones.add(phone)) return 'الرقم مسجّل مسبقًا.';
              _show(_View.catalog);
            } else {
              if (!_registeredPhones.contains(phone)) {
                return 'سجّل هالرقم أولًا.';
              }
              _show(_View.catalog);
            }
            return null;
          },
          switchMode: () =>
              _show(_view == _View.login ? _View.register : _View.login),
          openDemoOwner: () => _show(_View.owner),
        ),
        _View.catalog => _Catalog(
          books: _books,
          logout: () => _show(_View.login),
          openOrders: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (context) => widget.ordersPage(context, [
                for (final (index, book) in _books.indexed)
                  if (book.quantity > 0) (id: index, title: book.title),
              ]),
            ),
          ),
        ),
        _View.owner => _OwnerScreen(
          books: _books,
          exit: () => _show(_View.login),
          add: (book) => setState(() => _books.add(book)),
          openOrders: () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: widget.ownerOrdersPage),
          ),
        ),
      },
    );
  }
}

class _PhoneScreen extends StatefulWidget {
  const _PhoneScreen({
    super.key,
    required this.registering,
    required this.onSubmit,
    required this.switchMode,
    required this.openDemoOwner,
  });

  final bool registering;
  final String? Function(String) onSubmit;
  final VoidCallback switchMode;
  final VoidCallback openDemoOwner;

  @override
  State<_PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<_PhoneScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  String _normalize(String raw) {
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    final input = raw.replaceAll(RegExp(r'[\s-]'), '');
    return input.replaceAllMapped(RegExp(r'[٠-٩۰-۹]'), (match) {
      final digit = match[0]!;
      final index = arabic.indexOf(digit);
      return (index >= 0 ? index : persian.indexOf(digit)).toString();
    });
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final error = widget.onSubmit(_normalize(_phone.text));
    if (error != null) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.registering ? 'إنشاء حساب' : 'تسجيل الدخول';
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة الاستعارة')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              LibraryBanner(title),
              const SizedBox(height: 8),
              const Text('تجربة محلية. استخدم رقمًا تجريبيًا.'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم الموبايل',
                  border: OutlineInputBorder(),
                ),
                validator: (value) =>
                    RegExp(r'^\+?[0-9]{7,15}$')
                        .hasMatch(_normalize(value ?? ''))
                    ? null
                    : 'أدخل رقم موبايل صالحًا.',
                onChanged: (_) {
                  if (_error != null) setState(() => _error = null);
                },
                onFieldSubmitted: (_) => _submit(),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _submit, child: Text(title)),
              TextButton(
                onPressed: widget.switchMode,
                child: Text(
                  widget.registering ? 'عندي حساب' : 'سجّل حسابًا جديدًا',
                ),
              ),
              TextButton(
                onPressed: widget.openDemoOwner,
                child: const Text('تجربة واجهة صاحب المكتبة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Book {
  const _Book(
    this.title,
    this.category,
    this.author,
    this.quantity,
    this.price,
    this.description,
  );

  final String title;
  final String category;
  final String author;
  final int quantity;
  final double price;
  final String description;
}

class _BookBrowser extends StatefulWidget {
  const _BookBrowser({required this.books, required this.availableOnly});

  final List<_Book> books;
  final bool availableOnly;

  @override
  State<_BookBrowser> createState() => _BookBrowserState();
}

class _BookBrowserState extends State<_BookBrowser> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final groups = <String, List<_Book>>{};
    for (final book in widget.books) {
      if (widget.availableOnly && book.quantity == 0) continue;
      if (!book.title.toLowerCase().contains(_query) &&
          !book.category.toLowerCase().contains(_query)) {
        continue;
      }
      (groups[book.category] ??= []).add(book);
    }
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (value) =>
                setState(() => _query = value.trim().toLowerCase()),
            decoration: const InputDecoration(
              labelText: 'ابحث باسم الكتاب أو التصنيف',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        Expanded(
          child: groups.isEmpty
              ? Center(
                  child: Text(
                    _query.isEmpty
                        ? 'ما في كتب للعرض حاليًا.'
                        : 'ما في نتائج لهالبحث.',
                  ),
                )
              : ListView(
                  children: [
                    for (final group in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          group.key,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      for (final book in group.value)
                        ListTile(
                          leading: BookCover(book.title.hashCode, width: 35),
                          title: Text(book.title),
                          subtitle: Text(
                            widget.availableOnly
                                ? book.author
                                : 'الكمية: ${book.quantity}',
                          ),
                          trailing: const Icon(Icons.chevron_left),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => Directionality(
                                textDirection: TextDirection.rtl,
                                child: Scaffold(
                                  appBar: AppBar(
                                    title: const Text('تفاصيل الكتاب'),
                                  ),
                                  body: ListView(
                                    padding: const EdgeInsets.all(16),
                                    children: [
                                      Text(
                                        book.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineSmall,
                                      ),
                                      Text('التصنيف: ${book.category}'),
                                      Text('المؤلف: ${book.author}'),
                                      Text('الكمية المتوفرة: ${book.quantity}'),
                                      Text('السعر: ${book.price}'),
                                      const SizedBox(height: 12),
                                      Text(book.description),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _Catalog extends StatelessWidget {
  const _Catalog({
    required this.books,
    required this.logout,
    required this.openOrders,
  });

  final List<_Book> books;
  final VoidCallback logout;
  final VoidCallback openOrders;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الكتب المتوفرة'),
        actions: [
          if (const String.fromEnvironment('BOOK_LENDING_API_URL').isNotEmpty)
            IconButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder: (_) => _ServerCatalog(
                    baseUrl: Uri.parse(
                      const String.fromEnvironment('BOOK_LENDING_API_URL'),
                    ),
                  ),
                ),
              ),
              tooltip: 'الكتب من الخادم',
              icon: const Icon(Icons.cloud_download_outlined),
            ),
          IconButton(
            onPressed: logout,
            tooltip: 'تسجيل الخروج',
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _BookBrowser(books: books, availableOnly: true),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: openOrders,
            icon: const Icon(Icons.receipt_long),
            label: const Text('طلباتي'),
          ),
        ),
      ),
    );
  }
}

class _OwnerScreen extends StatelessWidget {
  const _OwnerScreen({
    required this.books,
    required this.exit,
    required this.add,
    required this.openOrders,
  });

  final List<_Book> books;
  final VoidCallback exit;
  final ValueChanged<_Book> add;
  final VoidCallback openOrders;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('صاحب المكتبة · تجريبي'),
      leading: BackButton(onPressed: exit),
      actions: [
        IconButton(
          onPressed: openOrders,
          tooltip: 'إدارة الطلبات',
          icon: const Icon(Icons.receipt_long),
        ),
      ],
    ),
    body: _BookBrowser(books: books, availableOnly: false),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () async {
        final book = await Navigator.of(context).push<_Book>(
          MaterialPageRoute<_Book>(builder: (_) => const _AddBookScreen()),
        );
        if (!context.mounted || book == null) return;
        add(book);
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('تمت إضافة الكتاب')));
      },
      icon: const Icon(Icons.add),
      label: const Text('إضافة كتاب'),
    ),
  );
}

class _AddBookScreen extends StatefulWidget {
  const _AddBookScreen();

  @override
  State<_AddBookScreen> createState() => _AddBookScreenState();
}

class _AddBookScreenState extends State<_AddBookScreen> {
  final _form = GlobalKey<FormState>();
  final _fields = List.generate(6, (_) => TextEditingController());
  static const _labels = [
    'اسم الكتاب',
    'التصنيف',
    'اسم المؤلف',
    'الكمية المتوفرة',
    'السعر',
    'وصف الكتاب',
  ];

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    super.dispose();
  }

  String? _validate(int index, String? value) {
    final input = value?.trim() ?? '';
    if (input.isEmpty) return 'هالحقل مطلوب.';
    if (index == 3 && (int.tryParse(input) ?? -1) < 0) {
      return 'أدخل عددًا صحيحًا من صفر فما فوق.';
    }
    if (index == 4) {
      final price = double.tryParse(input);
      if (price == null || !price.isFinite || price < 0) {
        return 'أدخل سعرًا صالحًا.';
      }
    }
    return null;
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final values = _fields.map((field) => field.text.trim()).toList();
    Navigator.pop(
      context,
      _Book(
        values[0],
        values[1],
        values[2],
        int.parse(values[3]),
        double.parse(values[4]),
        values[5],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('إضافة كتاب')),
      body: SafeArea(
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var index = 0; index < _fields.length; index++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: _fields[index],
                      decoration: InputDecoration(
                        labelText: _labels[index],
                        border: const OutlineInputBorder(),
                      ),
                      keyboardType: switch (index) {
                        3 => TextInputType.number,
                        4 => const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        _ => TextInputType.text,
                      },
                      maxLines: index == 5 ? 3 : 1,
                      validator: (value) => _validate(index, value),
                    ),
                  ),
                FilledButton(onPressed: _save, child: const Text('حفظ الكتاب')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _ServerCatalog extends StatefulWidget {
  const _ServerCatalog({required this.baseUrl});

  final Uri baseUrl;

  @override
  State<_ServerCatalog> createState() => _ServerCatalogState();
}

class _ServerCatalogState extends State<_ServerCatalog> {
  late Future<List<CatalogBook>> _books;

  @override
  void initState() {
    super.initState();
    _books = fetchAvailableBooks(widget.baseUrl);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('الكتب من الخادم')),
      body: FutureBuilder<List<CatalogBook>>(
        future: _books,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _books = fetchAvailableBooks(widget.baseUrl);
                }),
                child: const Text('تعذّر الاتصال بالخادم. إعادة المحاولة'),
              ),
            );
          }
          return _BookBrowser(
            books: [
              for (final book in snapshot.requireData)
                _Book(
                  book.title,
                  book.category,
                  book.author,
                  book.quantity,
                  book.price,
                  book.description,
                ),
            ],
            availableOnly: true,
          );
        },
      ),
    ),
  );
}
