import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:flutter/material.dart' show DateTimeRange;

typedef Json = Map<String, dynamic>;

class LendingApi {
  LendingApi(this.baseUrl) {
    final local = const {
      '127.0.0.1',
      'localhost',
      '10.0.2.2',
    }.contains(baseUrl.host);
    if (baseUrl.scheme != 'https' && !(baseUrl.scheme == 'http' && local)) {
      throw ArgumentError('Expected HTTPS or a local development server');
    }
  }

  final Uri baseUrl;
  String? _token;
  bool isOwner = false;
  bool needsPassword = false;
  Json profile = {};
  bool get showcase =>
      baseUrl.port == 8138 &&
      const {'10.0.2.2', '127.0.0.1', 'localhost'}.contains(baseUrl.host);
  static const _vault = FlutterSecureStorage();
  String get _entry => 'waraq.$baseUrl';
  bool consent = false;

  Future<void> persist(bool remember) async {
    if (_token == null || showcase) return;
    if (remember) {
      await _request('POST', 'auth/browser', body: {'remember': true});
      await _vault.write(key: _entry, value: _token);
    } else {
      await _vault.delete(key: _entry);
    }
  }

  Future<bool> restore() async {
    if (showcase) return false;
    try {
      final token = await _vault.read(key: _entry);
      if (token == null) return false;
      _token = token;
      _accept(await _request('GET', 'auth/me'));
      return true;
    } catch (error) {
      _token = null;
      if (error is ApiFailure && error.status == 401) {
        await _vault.delete(key: _entry);
      }
      return false;
    }
  }

  void _accept(Json data) {
    profile = data['user'] as Json;
    needsPassword = profile['needs_password'] == true;
    isOwner = profile['role'] == 'owner';
    _token = data['token'] as String? ?? _token;
  }

  Future<void> presentation() async {
    if (!showcase) throw StateError('Local demo only');
    _accept(await _request('POST', 'showcase/borrower'));
  }

  Future<bool> passwordLogin(String phone, String password) async {
    final data = await _request(
      'POST',
      'auth/sign-in',
      body: {'phone': phone, 'password': password},
    );
    if (data['token'] == null) return false;
    _accept(data);
    return true;
  }

  Future<void> startReset(String phone) async {
    await _request(
      'POST',
      'auth/request-otp',
      body: {'phone': phone, 'purpose': 'reset'},
    );
  }

  Future<bool> completeReset(String phone, String code, String password) async {
    final data = await _request(
      'POST',
      'auth/verify-otp',
      body: {
        'phone': phone,
        'code': code,
        'purpose': 'reset',
        'password': password,
        'password_confirmation': password,
      },
    );
    if (data['reset'] == true) return false;
    _accept(data);
    return true;
  }

  Future<Json> updateProfile(Json values) async {
    profile =
        (await _request('PATCH', 'profile', body: values))['user'] as Json;
    return profile;
  }

  Future<Json> notices() => _request('GET', 'notices');
  Future<void> readNotices() async {
    await _request('PATCH', 'notices', body: {});
  }

  Future<List<Json>> holds() async =>
      ((await _request('GET', 'holds'))['holds'] as List).cast<Json>();
  Future<void> release(int id) async {
    await _request('DELETE', 'holds/$id');
  }

  Future<void> hold(int book, String kind) async {
    await _request('PUT', 'holds/$book', body: {'kind': kind});
  }

  Future<void> extension(int order, int item, String date) async {
    await _request(
      'POST',
      'orders/$order/items/$item/extension',
      body: {'requested_date': date},
    );
  }

  Future<void> changePassword(
    String current,
    String password,
    String repeat,
  ) async {
    await _request(
      'PATCH',
      'auth/password',
      body: {
        if (!needsPassword) 'current_password': current,
        'password': password,
        'password_confirmation': repeat,
      },
    );
    needsPassword = false;
  }

  Future<List<Json>> cart() async =>
      ((await _request('GET', 'cart'))['items'] as List).cast<Json>();
  Future<void> updateCart(int id, int quantity, String date) async {
    if (quantity == 0) {
      await _request('DELETE', 'cart/$id');
    } else {
      await _request(
        'PUT',
        'cart/$id',
        body: {'quantity': quantity, 'return_date': date},
      );
    }
  }

  Future<List<int>> checkout(List<Json> items, String address) async {
    final data = await _request(
      'POST',
      'orders',
      body: {
        'from_cart': true,
        'items': items,
        'delivery_address': address,
        'payment_info': 'cash',
      },
    );
    return (data['order_ids'] as List).cast<int>();
  }

  // [HTTP] Encode the request, attach the session token, and decode Laravel's JSON.
  Future<Json> _request(
    String method,
    String path, {
    Json? body,
    Map<String, String>? query,
  }) async {
    final endpoint = baseUrl
        .resolve('/api/$path')
        .replace(queryParameters: query);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      // [F2] فتح الاتصال بالخادم
      final request = await client.openUrl(method, endpoint);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      // [F2] إرفاق رمز الجلسة
      if (_token case final token?) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(
        const Duration(seconds: 17),
      );
      final content = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 17));
      // [F2] تحويل رد الخادم من JSON
      final data = jsonDecode(content) as Json;
      // [F2] التحقق من نجاح الطلب
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiFailure(response.statusCode, data['message'] as String?);
      }
      return data;
    } finally {
      client.close(force: true);
    }
  }

  // [AUTH] Registration, OTP login, and logout endpoints.
  Future<void> confirmReceipt(int id) async {
    await _request('POST','orders/$id/confirm-receipt');
  }

  Future<Json> recovery(String step, Json body) =>
      _request('POST','auth/recovery/$step',body: body);

  Future<bool> verifyEmail(Json body) async {
    final data = await _request('POST','profile/email',body: body);
    if(data['user']==null) return false;
    _accept(data);
    return true;
  }

  Future<void> register(String name, String phone, String password, String email, String confirmation) async {
    await _request(
      'POST',
      'auth/register',
      body: {
        'name': name,
        'phone': phone,
        'password': password,
        'email': email,'password_confirmation':confirmation,
        'role': 'borrower',
      },
    );
  }

  Future<void> requestCode(String phone) async {
    await _request('POST', 'auth/request-otp', body: {'phone': phone,'existing_only':true});
  }

  Future<void> verifyCode(String phone, String code) async {
    final data = await _request(
      'POST',
      'auth/verify-otp',
      body: {'phone': phone, 'code': code, 'consent': consent},
    );
    _accept(data);
  }

  Future<void> logout() async {
    try {
      await _request('POST', 'auth/logout');
    } on ApiFailure catch (error) {
      if (error.status != 401) rethrow;
    }
    _token = null;
    isOwner = false;
    profile = {};
    if (!showcase) {
      try {
        await _vault.delete(key: _entry);
      } catch (_) {
        /* Server session is already revoked. */
      }
    }
  }

  // [BOOKS] Catalog search, category filter, and book details.
  // [F2] إرسال معايير البحث
  Future<List<Json>> books(String search, {required bool byCategory}) async {
    final data = await _request(
      'GET',
      'books',
      // [F2] اختيار معيار البحث أو جلب الكل
      query: {
        'availability': 'all',
        if (search.isNotEmpty) (byCategory ? 'category' : 'search'): search,
      },
    );
    return (data['books'] as List).cast<Json>();
  }

  // [F2] جلب المفضلة
  Future<List<Json>> favorites() async =>
      ((await _request('GET', 'favorites'))['books'] as List).cast<Json>();

  // [F2] حفظ الكتاب أو إزالته من المفضلة
  Future<void> favorite(int id, bool saved) async {
    await _request(saved ? 'PUT' : 'DELETE', 'favorites/$id');
  }

  Future<Json> alerts() => _request('GET', 'alerts');
  Future<Json> report(DateTimeRange range) => _request(
    'GET',
    'report',
    query: {
      'from': range.start.toIso8601String().split('T').first,
      'to': range.end.toIso8601String().split('T').first,
    },
  );

  // [F2] جلب تفاصيل الكتاب
  Future<Json> book(int id) async =>
      (await _request('GET', 'books/$id'))['book'] as Json;

  Future<List<Json>> categories() async =>
      ((await _request('GET', 'categories'))['categories'] as List)
          .cast<Json>();

  // [ORDERS] List and submit borrowing requests for the signed-in user.
  // [F2] جلب طلبات الحساب
  Future<List<Json>> orders() async =>
      ((await _request('GET', 'orders'))['orders'] as List).cast<Json>();

  Future<int> submitOrder(
    List<Json> items,
    String address,
    String payment,
  ) async {
    final result = await _request(
      'POST',
      'orders',
      body: {
        'items': items,
        'delivery_address': address,
        'payment_info': payment,
      },
    );
    return (result['order'] as Json)['id'] as int;
  }

  // [RECEIPT] Status updates use this endpoint for shipping and receipt.
  Future<void> setOrderStatus(int id, String status) async {
    await _request('PATCH', 'orders/$id/status', body: {'status': status});
  }

  // [PAYMENT] Update the paid/unpaid flag independently of delivery status.
  Future<void> setPaymentStatus(int id, bool paid) async {
    await _request(
      'PATCH',
      'orders/$id/payment-status',
      body: {'payment_status': paid ? 'paid' : 'unpaid'},
    );
  }

  Future<void> addBook(Json book) async {
    await _request('POST', 'books', body: book);
  }
}

class ApiFailure implements Exception {
  const ApiFailure(this.status, this.message);

  final int status;
  final String? message;
}
