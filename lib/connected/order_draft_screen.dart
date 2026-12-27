part of '../connected_library.dart';

// [ORDERS] Fetch available books for the borrowing form.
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
    pendingPageTitle: t('طلب استعارة جديد', 'New loan'),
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
