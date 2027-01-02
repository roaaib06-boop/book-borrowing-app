import 'dart:async';

import 'language.dart';
import 'library_style.dart';

import 'package:flutter/material.dart';

import 'lending_api.dart';
import 'orders/connected_orders_source.dart';
import 'orders/orders_screens.dart';

part 'connected/insights.dart';
part 'connected/account_screen.dart';
part 'connected/mail_flow.dart';
part 'connected/catalog_screen.dart';
part 'connected/manage_books_screen.dart';
part 'connected/order_draft_screen.dart';
part 'connected/load_state.dart';
part 'connected/reader_center.dart';

// Connected app shell switches between the signed-out and catalog screens.
class ConnectedLibrary extends StatefulWidget {
  const ConnectedLibrary({super.key, required this.api});
  final LendingApi api;

  @override
  State<ConnectedLibrary> createState() => _ConnectedLibraryState();
}

class _ConnectedLibraryState extends State<ConnectedLibrary> {
  bool _signedIn = false;
  void _enter() {
    final preferences = widget.api.profile['preferences'] as Json?;
    if (preferences?['lang'] != null) {
      english.value = preferences?['lang'] == 'en';
    }
    if (preferences?['tone'] != null) {
      nightMode.value = preferences?['tone'] == 'night';
    }
    setState(() => _signedIn = true);
  }

  @override
  void initState() {
    super.initState();
    widget.api.restore().then((ok) {
      if (mounted && ok && !_signedIn) _enter();
    });
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: readingDirection,
    child: _signedIn
        // [F2] فتح الفهرس بعد الدخول
        ? _LiveCatalog(
            api: widget.api,
            signedOut: () => setState(() => _signedIn = false),
          )
        : _AccountScreen(api: widget.api, signedIn: _enter),
  );
}

String _errorText(Object error) {
  if (error is ApiFailure) {
    return switch (error.status) {
      401 => t('انتهت جلسة الدخول.', 'Session expired.'),
      403 => t('هالعملية مو مسموحة لهالحساب.', 'Access denied.'),
      422 =>
        english.value
            ? "Check your input."
            : error.message ??
                  t('تحقّق من البيانات المدخلة.', 'Check your input.'),
      429 => t(
        'انتظر قليلاً قبل المحاولة مجدداً.',
        'Please wait before retrying.',
      ),
      409 => t(
        'تغيرت السلة. راجع الكميات والأسعار.',
        'Cart changed. Check stock and prices.',
      ),
      503 => t(
        'خدمة الرسائل غير مفعّلة على الخادم.',
        'SMS is not configured on the server.',
      ),
      502 => t('الخادم ما قدر يرسل رمز التحقق.', 'Could not send the code.'),
      _ => t('الخادم ما قدر يكمل العملية.', 'Request failed.'),
    };
  }
  return t(
    'تعذّر الاتصال بالخادم أو قراءة الرد.',
    'Unable to reach the server or read the response.',
  );
}
