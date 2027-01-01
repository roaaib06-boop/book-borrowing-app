part of '../connected_library.dart';

class _Insights extends StatefulWidget {
  const _Insights(this.api, this.alerts);
  final LendingApi api;
  final bool alerts;
  @override
  State<_Insights> createState() => _InsightsState();
}

class _InsightsState extends State<_Insights> {
  DateTimeRange range = DateTimeRange(
    start: DateTime.now().subtract(const Duration(days: 29)),
    end: DateTime.now(),
  );
  late Future<Json> data = fetch();
  Future<Json> fetch() =>
      widget.alerts ? widget.api.alerts() : widget.api.report(range);
  void refresh() => setState(() {
    data = fetch();
  });
  Future<void> choose() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(1900),
      lastDate: now,
      initialDateRange: range,
    );
    if (!mounted || picked == null) return;
    range = picked;
    refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.alerts
            ? t('التنبيهات', 'Notifications')
            : t('التقارير', 'Reports'),
      ),
      actions: [
        IconButton(onPressed: refresh, icon: const Icon(Icons.refresh)),
      ],
    ),
    body: Column(
      children: [
        if (!widget.alerts)
          OutlinedButton.icon(
            onPressed: choose,
            icon: const Icon(Icons.date_range),
            label: Text(
              '${MaterialLocalizations.of(context).formatMediumDate(range.start)} – ${MaterialLocalizations.of(context).formatMediumDate(range.end)}',
            ),
          ),
        Expanded(
          child: _Load<Json>(
            future: data,
            retry: refresh,
            show: (result) {
              if (widget.alerts) {
                final alerts = (result['alerts'] as List).cast<Json>();
                if (alerts.isEmpty) {
                  return Center(
                    child: Text(t('لا توجد تنبيهات', 'No notifications')),
                  );
                }
                return ListView(
                  children: [
                    for (final item in alerts)
                      Card(
                        child: ListTile(
                          leading: const Icon(
                            Icons.notifications_active_outlined,
                          ),
                          title: Text(
                            widget.api.isOwner
                                ? '${t('طلب جديد', 'New order')} #${item['id']}'
                                : item['title'] as String,
                          ),
                          subtitle: Text(
                            widget.api.isOwner
                                ? t('بانتظار التحضير', 'Pending')
                                : '${remaining(item['days'] as int)} · ${item['return_date']}',
                          ),
                        ),
                      ),
                  ],
                );
              }
              final orders = (result['orders'] as List).cast<Json>();
              final books = (result['books'] as List).cast<Json>();
              return ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  Text(t('حسب تاريخ إنشاء الطلب', 'By order creation date')),
                  section(
                    t('الطلبات حسب الحالة', 'Orders by status'),
                    orders,
                    'total',
                    (row) => statusName(row['status']),
                  ),
                  section(
                    t('النسخ المستعارة', 'Borrowed copies'),
                    books,
                    'copies',
                    (row) => row['title'],
                  ),
                  Text(
                    t(
                      'نحسب النسخ في الطلبات المرسلة والمستلمة فقط.',
                      'Includes sent and received orders only.',
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
  Widget section(
    String label,
    List<Json> rows,
    String key,
    String Function(Json) title,
  ) {
    final total = rows.fold<int>(
      0,
      (sum, r) => sum + int.parse(r[key].toString()),
    );
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 14),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$label  ·  $total',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            for (final row in rows) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Text(title(row))),
                  Text(row[key].toString()),
                ],
              ),
              const SizedBox(height: 6),
              LinearProgressIndicator(
                value: total == 0 ? 0 : int.parse(row[key].toString()) / total,
                minHeight: 8,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String remaining(int days) => days < 0
      ? '${t('أيام التأخير', 'Days overdue')} ${-days}'
      : days == 0
      ? t('الإرجاع اليوم', 'Due today')
      : '${t('الأيام المتبقية', 'Days left')} $days';
  String statusName(String status) => switch (status) {
    'sent' => t('تم الإرسال', 'Sent'),
    'received' => t('مستلمة', 'Received'),
    'preparing' => t('قيد التحضير', 'Preparing'),
    _ => t('بانتظار التحضير', 'Pending'),
  };
}

class _LanguageSwitch extends StatelessWidget {
  const _LanguageSwitch();
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => english.value = !english.value,
    child: Text(t('EN', 'عربي')),
  );
}
