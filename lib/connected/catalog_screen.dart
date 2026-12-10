part of '../connected_library.dart';

// [BOOKS] Search and detail screens for the server catalog.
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
