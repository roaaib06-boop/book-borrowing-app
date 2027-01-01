part of '../connected_library.dart';

// [BOOKS] Search and detail screens for the server catalog.
// [F2] فهرس الكتب
class _LiveCatalog extends StatefulWidget {
  const _LiveCatalog({required this.api, required this.signedOut});
  final LendingApi api;
  final VoidCallback signedOut;

  @override
  State<_LiveCatalog> createState() => _LiveCatalogState();
}

// [F2] حالة الفهرس
class _LiveCatalogState extends State<_LiveCatalog> {
  bool savedOnly = false;
  bool _includeUnavailable = false;
  final saved = <int>{};
  final changing = <int>{};
  final alerts = ValueNotifier<List<Json>>([]);
  Timer? timer;
  bool fetching = false;
  // [F2] تحديث التنبيهات
  Future<void> poll() async {
    if (fetching || !mounted) return;
    fetching = true;
    try {
      final rows = ((await widget.api.alerts())['alerts'] as List).cast<Json>();
      if (!mounted) return;
      final old = alerts.value
          .map((e) => [e['id'], e['item_id'], e['days']].join(':'))
          .toSet();
      alerts.value = rows;
      if (rows.any(
        (e) => !old.contains([e['id'], e['item_id'], e['days']].join(':')),
      )) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              widget.api.isOwner
                  ? t('طلبات جديدة بانتظارك', 'New orders pending')
                  : t('راجع مواعيد الإرجاع', 'Check your due dates'),
            ),
            action: SnackBarAction(
              label: t('عرض', 'View'),
              onPressed: () => openPanel(true),
            ),
          ),
        );
      }
    } catch (_) {
      // Opening the inbox shows failures and provides a retry action.
    } finally {
      fetching = false;
    }
  }

  Future<void> openPanel(bool inbox) async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => _Insights(widget.api, inbox)),
    );
    if (mounted && inbox) poll();
  }

  // [F2] تحميل المفضلة
  Future<void> loadSaved() async {
    try {
      final rows = await widget.api.favorites();
      if (!mounted) return;
      setState(() {
        saved.clear();
        saved.addAll(rows.map((b) => b['id'] as int));
      });
    } catch (_) {
      // Favorites can also be retried from their own tab.
    }
  }

  // [F2] منع تكرار ضغط القلب
  Future<bool> toggle(int id) async {
    if (!changing.add(id)) return saved.contains(id);
    setState(() {});
    try {
      // [F2] تحديد إضافة المفضلة أو إزالتها
      final add = !saved.contains(id);
      await widget.api.favorite(id, add);
      if (!mounted) return add;
      if (add) {
        // [F2] إضافة الكتاب للمفضلة
        saved.add(id);
      } else {
        // [F2] إزالة الكتاب من المفضلة
        saved.remove(id);
      }
      if (savedOnly) _refresh();
    } catch (error) {
      // [F2] خطأ تحديث المفضلة
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_errorText(error))));
      }
    } finally {
      if (mounted) setState(() => changing.remove(id));
    }
    return saved.contains(id);
  }

  // [F2] نص البحث ونوعه
  final _search = TextEditingController();
  bool _byCategory = false;
  bool _loggingOut = false;
  late Future<List<Json>> _books;

  @override
  // [F2] تحميل الفهرس أول مرة
  void initState() {
    super.initState();
    loadSaved();
    poll(); //فحص فوري للتنبيهات
    timer = Timer.periodic(const Duration(minutes: 1), (_) => poll());
    _books = widget.api.books('', byCategory: false);
  }

  @override
  // [F2] إيقاف المؤقت وتحرير الموارد
  void dispose() {
    timer?.cancel();
    alerts.dispose();
    _search.dispose();
    super.dispose();
  }

  // [F2] تحديث نتائج البحث والمفضلة
  void _refresh() => setState(() {
    _books = savedOnly
        // [F2] تحميل قائمة المفضلة
        ? widget.api.favorites().then((rows) {
            saved.clear();
            saved.addAll(rows.map((b) => b["id"] as int));
            return rows;
          })
        : widget.api.books(_search.text.trim(), byCategory: _byCategory);
  });

  // [F2] تسجيل الخروج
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
      titleSpacing: 12,
      title: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          widget.api.isOwner
              ? t('كتب المكتبة', 'Library')
              : t('الكتب المتوفرة', 'Books'),
        ),
      ),
      actions: [
        const _LanguageSwitch(),
        IconButton(
          icon: const Icon(Icons.person_outline),
          tooltip: t('مساحتي', 'My space'),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => _ReaderCenter(widget.api),
              ),
            );
            if (mounted) {
              _refresh();
              poll();
            }
          },
        ),
        IconButton(
          tooltip: t('تغيير كلمة المرور', 'Change password'),
          icon: const Icon(Icons.lock_outline),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => _PasswordScreen(widget.api),
            ),
          ),
        ),
        IconButton(
          tooltip: t('التنبيهات', 'Notifications'),
          onPressed: () => openPanel(true),
          icon: ValueListenableBuilder<List<Json>>(
            valueListenable: alerts,
            builder: (_, rows, child) => Badge.count(
              count: rows.length,
              isLabelVisible: rows.isNotEmpty,
              child: const Icon(Icons.notifications_none),
            ),
          ),
        ),

        IconButton(
          tooltip: t('تسجيل الخروج', 'Sign out'),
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
            label: Text(t('إضافة كتاب', 'Add book')),
          )
        : FloatingActionButton.extended(
            onPressed: () async {
              await _openCart(context, widget.api);
              if (mounted) _refresh();
            },
            icon: const Icon(Icons.shopping_bag_outlined),
            label: Text(t('السلة', 'Cart')),
          ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton.filledTonal(
              tooltip: t('المفضلة', 'Favorites'),
              icon: Icon(savedOnly ? Icons.favorite : Icons.favorite_border),
              onPressed: () {
                // [F2] عرض المفضلة فقط
                savedOnly = !savedOnly;
                _search.clear();
                _refresh();
              },
            ),
            IconButton.filledTonal(
              tooltip: t('التقارير', 'Reports'),
              icon: const Icon(Icons.bar_chart),
              onPressed: () => openPanel(false),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                // [F2] فتح الطلبات حسب الدور
                final store = ConnectedOrdersSource(widget.api);
                await Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => widget.api.isOwner
                        ? OwnerOrdersScreen(store: store)
                        : MyOrdersScreen(source: store),
                  ),
                );
                // [F2] تحديث الفهرس بعد الرجوع
                if (mounted) {
                  _refresh();
                  poll();
                }
              },
              icon: const Icon(Icons.receipt_long),
              label: Text(
                widget.api.isOwner
                    ? t('إدارة الطلبات', 'Orders')
                    : t('طلباتي', 'My orders'),
              ),
            ),
          ],
        ),
      ),
    ),
    body: Column(
      children: [
        if (MediaQuery.sizeOf(context).height > 640)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: LibraryBanner(
              savedOnly
                  ? t('المفضلة', 'Favorites')
                  : t('اكتشف كتابك القادم', 'Discover your next read'),
            ),
          ),
        if (!savedOnly)
          Padding(
            padding: const EdgeInsets.all(12),
            // [F2] حقل البحث
            child: SearchBar(
              controller: _search,
              hintText: _byCategory
                  ? t('اسم التصنيف', 'Category')
                  : t('عنوان الكتاب أو المؤلف', 'Title or author'),
              onSubmitted: (_) => _refresh(),
              trailing: [
                if (!widget.api.isOwner)
                  IconButton(
                    tooltip: _includeUnavailable
                        ? t('المتاح فقط', 'Available only')
                        : t(
                            'عرض الكتب النافدة أيضاً',
                            'Include unavailable books',
                          ),
                    icon: Icon(
                      _includeUnavailable
                          ? Icons.inventory_2
                          : Icons.inventory_2_outlined,
                    ),
                    onPressed: () => setState(
                      () => _includeUnavailable = !_includeUnavailable,
                    ),
                  ),
                IconButton(
                  tooltip: t('بحث', 'Search'),
                  // [F2] تنفيذ البحث بالزر
                  onPressed: _refresh,
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
          ),
        if (!savedOnly)
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(t('العنوان أو المؤلف', 'Title or author')),
                selected: !_byCategory,
                onSelected: (_) {
                  // [F2] البحث بالعنوان
                  _byCategory = false;
                  _refresh();
                },
              ),
              ChoiceChip(
                label: Text(t('حسب التصنيف', 'Category')),
                selected: _byCategory,
                onSelected: (_) {
                  // [F2] البحث بالتصنيف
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
            show: (allBooks) {
              final books =
                  savedOnly || _includeUnavailable || widget.api.isOwner
                  ? allBooks
                  : allBooks
                        .where((b) => (b['quantity'] as int? ?? 1) > 0)
                        .toList();
              // [F2] المفضلة فارغة أو لا توجد نتائج
              if (books.isEmpty) {
                return Center(
                  child: Text(
                    savedOnly
                        ? t('المفضلة فارغة', 'No favorites yet')
                        : t('ما في كتب مطابقة.', 'No matches.'),
                  ),
                );
              }
              // [F2] تجميع الكتب حسب التصنيف
              final groups = <String, List<Json>>{};
              for (final book in books) {
                (groups[_category(book)] ??= []).add(book);
              }

              return RefreshIndicator(
                onRefresh: () async {
                  _refresh();
                  try {
                    await _books;
                  } catch (_) {
                    /* _Load shows retry. */
                  }
                  await poll();
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 100),
                  children: [
                    for (final group in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.auto_stories_outlined,
                              size: 20,
                              color: brass,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                group.key,
                                style: editorial(21).copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Expanded(child: Divider()),
                          ],
                        ),
                      ),
                      LayoutBuilder(
                        builder: (context, box) {
                          // [F2] عدد الأعمدة حسب عرض الشاشة
                          final columns = (box.maxWidth / 150).floor().clamp(
                            1,
                            5,
                          );
                          final width =
                              (box.maxWidth - 12 * (columns - 1)) / columns;
                          return Wrap(
                            spacing: 12,
                            runSpacing: 14,
                            children: [
                              for (final book in group.value)
                                SizedBox(
                                  width: width,
                                  child: _BookTile(
                                    book: book,
                                    api: widget.api,
                                    // [F2] حالة القلب في الفهرس
                                    favorite: saved.contains(book['id']),
                                    onSave: changing.contains(book['id'])
                                        ? null
                                        : () => toggle(book['id']),
                                    open: () =>
                                        Navigator.of(context).push<void>(
                                          MaterialPageRoute(
                                            // [F2] فتح تفاصيل الكتاب
                                            builder: (_) => _LiveBookDetails(
                                              saved: saved.contains(book['id']),
                                              toggle: () => toggle(book['id']),
                                              api: widget.api,
                                              // [F2] تمرير رقم الكتاب للتفاصيل
                                              id: book['id'] as int,
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}

// [F2] اسم التصنيف البديل
String _category(Json book) =>
    (book['category'] as Json?)?[english.value ? 'name_en' : 'name_ar']
        as String? ??
    (book['category'] as Json?)?['name'] as String? ??
    t('بلا تصنيف', 'Uncategorized');

// [F2] شاشة تفاصيل الكتاب
class _LiveBookDetails extends StatefulWidget {
  const _LiveBookDetails({
    required this.api,
    required this.id,
    required this.saved,
    required this.toggle,
  });
  final bool saved;
  final Future<bool> Function() toggle;
  final LendingApi api;
  final int id;

  @override
  State<_LiveBookDetails> createState() => _LiveBookDetailsState();
}

class _LiveBookDetailsState extends State<_LiveBookDetails> {
  late Future<Json> _book;
  late bool saved = widget.saved;
  bool updating = false;
  // [F2] تحديث قلب المفضلة
  Future<void> change() async {
    setState(() => updating = true);
    final result = await widget.toggle();
    if (mounted) {
      setState(() {
        saved = result;
        updating = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    // [F2] جلب الكتاب برقمه
    _book = widget.api.book(widget.id);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: readingDirection,
    child: Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            tooltip: t('المفضلة', 'Favorites'),
            onPressed: updating ? null : change,
            icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
          ),
        ],
        title: Text(t('تفاصيل الكتاب', 'Book details')),
      ),
      body: _Load<Json>(
        future: _book,
        retry: () => setState(() {
          _book = widget.api.book(widget.id);
        }),
        show: (book) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: parchment,
                borderRadius: BorderRadius.circular(22),
              ),
              // [F2] غلاف الكتاب
              child: Center(child: BookCover(book['id'] as int, width: 140)),
            ),
            const SizedBox(height: 24),
            // [F2] عنوان الكتاب
            Text(
              book['title'] as String,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text(
              // [F2] عرض معلومات الكتاب
              t('التصنيف: ${_category(book)}', 'Category: ${_category(book)}'),
            ),
            // [F2] اسم المؤلف
            Text(t('المؤلف: ${book['author']}', 'Author: ${book['author']}')),
            // [F2] الكمية المتوفرة
            Text(
              t(
                'الكمية المتوفرة: ${book['quantity']}',
                'Available: ${book['quantity']}',
              ),
            ),
            // [F2] سعر الكتاب
            Text(t('السعر: ${book['price']}', 'Price: ${book['price']}')),
            // [F2] وصف الكتاب
            Text(book['description'] as String? ?? ''),
            if (book['isbn'] != null) Text("ISBN · ${book['isbn']}"),
            if (!widget.api.isOwner) ...[
              _AddToCart(widget.api, book),
              _HoldButton(widget.api, book),
            ],
          ],
        ),
      ),
    ),
  );
}

// [F2] بطاقة الكتاب
class _BookTile extends StatelessWidget {
  const _BookTile({
    required this.book,
    required this.api,
    required this.favorite,
    required this.onSave,
    required this.open,
  });
  final Json book;
  final LendingApi api;
  final bool favorite;
  final VoidCallback? onSave;
  final VoidCallback open;
  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      // [F2] فتح الكتاب بالضغط على البطاقة
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              Ink(
                color: parchment,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: BookCover(book['id'] as int, width: 83)),
                ),
              ),
              PositionedDirectional(
                top: 0,
                end: 0,
                child: IconButton(
                  tooltip: t('المفضلة', 'Favorites'),
                  // [F2] زر المفضلة في البطاقة
                  onPressed: onSave,
                  icon: CircleAvatar(
                    radius: 15,
                    backgroundColor: paper,
                    child: Icon(
                      favorite ? Icons.favorite : Icons.favorite_border,
                      color: favorite ? const Color(0xff974832) : olive,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book['title'] as String,
                  style: editorial(18)
                      .copyWith(color: Theme.of(context).colorScheme.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  book['author'] as String,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(book['price']?.toString() ?? ''),
                if (!api.isOwner) _AddToCart(api, book),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
