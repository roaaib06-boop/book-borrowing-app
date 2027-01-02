part of '../connected_library.dart';

// A guest only loads public endpoints.
class _GuestShelf extends StatefulWidget {
  const _GuestShelf(this.api);
  final LendingApi api;
  @override
  State<_GuestShelf> createState() => _GuestShelfState();
}

class _GuestShelfState extends State<_GuestShelf> {
  String query = '';
  late Future<List<Json>> books = widget.api.books('', byCategory: false);
  void fetch() => setState(() {
    books = widget.api.books(query, byCategory: false);
  });
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: readingDirection,
    child: Scaffold(
      appBar: AppBar(title: Text(t('التصفح كزائر', 'Guest catalog'))),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SearchBar(
              hintText: t('عنوان، مؤلف، تصنيف', 'Title, author, category'),
              onChanged: (v) => query = v,
              onSubmitted: (_) => fetch(),
              trailing: [
                IconButton(onPressed: fetch, icon: const Icon(Icons.search)),
              ],
            ),
          ),
          Expanded(
            child: _Load<List<Json>>(
              future: books,
              retry: fetch,
              show: (rows) => ListView(
                children: [
                  if (rows.isEmpty) Text(t('لا توجد نتائج', 'No results')),
                  for (final book in rows)
                    Card(
                      child: ExpansionTile(
                        title: Text(book['title']),
                        subtitle: Text(_category(book)),
                        childrenPadding: const EdgeInsets.all(16),
                        children: [
                          Text(book['author']),
                          Text(book['description'] ?? ''),
                          Text(
                            t(
                              "المتاح ${book['quantity']} · ${book['price']} ل.س",
                              "Available ${book['quantity']} · ${book['price']} SYP",
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              t('الدخول للاستعارة', 'Sign in to borrow'),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ReaderCenter extends StatefulWidget {
  const _ReaderCenter(this.api);
  final LendingApi api;
  @override
  State<_ReaderCenter> createState() => _ReaderCenterState();
}

class _ReaderCenterState extends State<_ReaderCenter> {
  late final name = TextEditingController(text: widget.api.profile['name']);
  late final address = TextEditingController(
    text: widget.api.profile['address'],
  );
  late bool notify =
      widget.api.profile['preferences']?['notifications'] != false;
  late Future<List<Json>> holds = widget.api.holds();
  late Future<Json> notices = widget.api.notices();
  bool busy = false;
  String? message;
  @override
  void dispose() {
    name.dispose();
    address.dispose();
    super.dispose();
  }

  void reload() => setState(() {
    holds = widget.api.holds();
    notices = widget.api.notices();
  });
  Future<void> run(Future<void> Function() op) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await op();
      if (mounted) {
        setState(() => message = t('حُفظت التغييرات', 'Saved'));
        reload();
      }
    } catch (e) {
      if (mounted) setState(() => message = _errorText(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String event(String kind) => switch (kind) {
    'reserved' => t('محجوز', 'Reserved'),
    'waiting' => t('قائمة الانتظار', 'Wait list'),
    'watch' => t('تنبيه التوفر', 'Watch'),
    'order' => t('طلب جديد', 'New order'),
    'preparing' => t('قيد التحضير', 'Preparing'),
    'sent' => t('تم الإرسال', 'Sent'),
    'paid' => t('مدفوع', 'Paid'),
    'unpaid' => t('غير مدفوع', 'Unpaid'),
    'received' => t('مستلم', 'Received'),
    'returned' => t('معاد', 'Returned'),
    'available' => t('متاح الآن', 'Available now'),
    'due' => t('موعد قريب', 'Due soon'),
    'late' => t('تأخير', 'Overdue'),
    'extended' => t('تم التمديد', 'Extended'),
    'declined' => t('رفض التمديد', 'Extension declined'),
    'extension' => t('طلب تمديد', 'Extension requested'),
    'reply' => t('رد المكتبة', 'Library reply'),
    'message' => t('رسالة جديدة', 'New message'),
    'low' => t('المخزون منخفض', 'Low stock'),
    'released' => t('إلغاء الحجز', 'Hold cancelled'),
    'address' => t('تحديث العنوان', 'Address updated'),
    'cancelled' => t('طلب ملغى', 'Order cancelled'),
    _ => kind,
  };
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: readingDirection,
    child: Scaffold(
      appBar: AppBar(
        title: Text(t('مساحتي', 'My space')),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: reload),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.api.profile['phone'] ?? '',
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            if(!widget.api.showcase && !widget.api.needsPassword)
              OutlinedButton.icon(
                icon:const Icon(Icons.mark_email_read_outlined),
                onPressed:()async{
                  final done=await Navigator.push<bool>(context,MaterialPageRoute(builder:(_)=>_MailFlow(widget.api,verify:true)));
                  if(mounted && done==true){setState(()=>message=t('تم توثيق البريد','Email verified'));}
                },
                label:Text(widget.api.profile['email']??t('توثيق البريد','Verify email')),
              ),
            _field(name, t('الاسم', 'Name')),
            _field(address, t('عنوان التسليم', 'Delivery address'), min: 0),
            SwitchListTile(
              value: notify,
              onChanged: (v) => setState(() => notify = v),
              title: Text(t('تفعيل الإشعارات', 'Notifications')),
            ),
            SwitchListTile(
              value: nightMode.value,
              onChanged: (v) => setState(() => nightMode.value = v),
              title: Text(t('الوضع الليلي', 'Night mode')),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () => run(() async {
                      await widget.api.updateProfile({
                        'name': name.text,
                        'address': address.text,
                        'preferences': {
                          'notifications': notify,
                          'lang': english.value ? 'en' : 'ar',
                          'tone': nightMode.value ? 'night' : 'sage',
                        },
                      });
                    }),
              child: Text(t('حفظ الملف الشخصي', 'Save profile')),
            ),
            if (message != null) Text(message!),
            const Divider(),
            Text(
              t('الحجوزات والانتظار', 'Holds and waiting list'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            _Load<List<Json>>(
              future: holds,
              retry: reload,
              show: (rows) => Column(
                children: [
                  if (rows.isEmpty) Text(t('لا توجد حجوزات', 'No holds')),
                  for (final row in rows)
                    ListTile(
                      title: Text(row['title']),
                      subtitle: Text(
                        [
                          event(row['kind']),
                          if (row['expires_at'] != null) row['expires_at'],
                        ].join(' · '),
                      ),
                      trailing: IconButton(
                        tooltip: t('إلغاء الحجز', 'Cancel hold'),
                        onPressed: busy
                            ? null
                            : () => run(() => widget.api.release(row['id'])),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                    ),
                ],
              ),
            ),
            const Divider(),
            _Load<Json>(
              future: notices,
              retry: reload,
              show: (result) => Column(
                children: [
                  Text(
                    t(
                      "إشعارات غير مقروءة · ${result['unread']}",
                      "Unread · ${result['unread']}",
                    ),
                  ),
                  if (result['unread'] > 0)
                    TextButton(
                      onPressed: busy
                          ? null
                          : () => run(widget.api.readNotices),
                      child: Text(t('قراءة الكل', 'Mark all as read')),
                    ),
                  for (final row in (result['notices'] as List).cast<Json>())
                    ListTile(
                      title: Text(event(row['event'])),
                      subtitle: Text(row['detail']),
                      leading: Icon(
                        row['read_at'] == null
                            ? Icons.mark_email_unread_outlined
                            : Icons.drafts_outlined,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HoldButton extends StatefulWidget {
  const _HoldButton(this.api, this.book);
  final LendingApi api;
  final Json book;
  @override
  State<_HoldButton> createState() => _HoldButtonState();
}

class _HoldButtonState extends State<_HoldButton> {
  bool busy = false;
  Future<void> submit(String kind) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.api.hold(widget.book['id'], kind);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('تم الحفظ في مساحتي', 'Saved to My space'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_errorText(e))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    children: [
      if (widget.book['quantity'] > 0)
        OutlinedButton(
          onPressed: busy ? null : () => submit('reserved'),
          child: Text(t('حجز ليوم واحد', 'Reserve for 24 hours')),
        )
      else ...[
        OutlinedButton(
          onPressed: busy ? null : () => submit('waiting'),
          child: Text(t('قائمة الانتظار', 'Join queue')),
        ),
        TextButton(
          onPressed: busy ? null : () => submit('watch'),
          child: Text(t('أعلمني عند التوفر', 'Notify when available')),
        ),
      ],
    ],
  );
}
