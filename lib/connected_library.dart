import 'package:flutter/material.dart';

import 'lending_api.dart';
import 'orders/create_order_screen.dart';
import 'orders/connected_orders_source.dart';
import 'orders/orders_screens.dart';

part 'connected/account_screen.dart';
part 'connected/catalog_screen.dart';
part 'connected/manage_books_screen.dart';
part 'connected/order_draft_screen.dart';
part 'connected/load_state.dart';

// Connected app shell switches between the signed-out and catalog screens.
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
