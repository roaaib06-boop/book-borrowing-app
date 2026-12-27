import 'dart:convert';
import 'dart:io';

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
      final request = await client.openUrl(method, endpoint);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (_token case final token?) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.write(jsonEncode(body));
      }
      final response = await request.close().timeout(
        const Duration(seconds: 10),
      );
      final content = await utf8.decoder
          .bind(response)
          .join()
          .timeout(const Duration(seconds: 10));
      final data = jsonDecode(content) as Json;
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiFailure(response.statusCode, data['message'] as String?);
      }
      return data;
    } finally {
      client.close(force: true);
    }
  }

  // [AUTH] Registration, OTP login, and logout endpoints.
  Future<void> register(String name, String phone, String password) async {
    await _request(
      'POST',
      'auth/register',
      body: {
        'name': name,
        'phone': phone,
        'password': password,
        'role': 'borrower',
      },
    );
  }

  Future<void> requestCode(String phone) async {
    await _request('POST', 'auth/request-otp', body: {'phone': phone});
  }

  Future<void> verifyCode(String phone, String code) async {
    final data = await _request(
      'POST',
      'auth/verify-otp',
      body: {'phone': phone, 'code': code},
    );
    isOwner = (data['user'] as Json)['role'] == 'owner';
    _token = data['token'] as String;
  }

  Future<void> logout() async {
    try {
      await _request('POST', 'auth/logout');
    } on ApiFailure catch (error) {
      if (error.status != 401) rethrow;
    }
    _token = null;
    isOwner = false;
  }

  // [BOOKS] Catalog search, category filter, and book details.
  Future<List<Json>> books(String search, {required bool byCategory}) async {
    final data = await _request(
      'GET',
      'books',
      query: search.isEmpty
          ? null
          : {(byCategory ? 'category' : 'search'): search},
    );
    return (data['books'] as List).cast<Json>();
  }

  Future<List<Json>> favorites() async =>
      ((await _request('GET', 'favorites'))['books'] as List).cast<Json>();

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

  Future<Json> book(int id) async =>
      (await _request('GET', 'books/$id'))['book'] as Json;

  Future<List<Json>> categories() async =>
      ((await _request('GET', 'categories'))['categories'] as List)
          .cast<Json>();

  // [ORDERS] List and submit borrowing requests for the signed-in user.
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
