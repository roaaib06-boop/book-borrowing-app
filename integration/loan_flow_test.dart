// Run only with an isolated, freshly seeded local showcase server on 8138.
import 'dart:convert';
import 'dart:io';

import 'package:book_borrowing_app/lending_api.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'Flutter client and Laravel share cart, owner state, payment and return',
    () async {
      final url = Uri.parse('http://127.0.0.1:8138');
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      String? owner;
      Future<Json> send(String method, String path, [Json? body]) async {
        final request = await client.openUrl(method, url.resolve('/api/$path'));
        request.headers.set('Accept', 'application/json');
        if (owner != null) {
          request.headers.set('Authorization', 'Bearer $owner');
        }
        if (body != null) {
          request.headers.contentType = ContentType.json;
          request.write(jsonEncode(body));
        }
        final response = await request.close();
        final data =
            jsonDecode(await utf8.decoder.bind(response).join()) as Json;
        expect(response.statusCode, 200, reason: path);
        return data;
      }

      expect((await send('GET', 'client'))['showcase'], true);
      owner = (await send('POST', 'showcase/owner'))['token'] as String;
      final api = LendingApi(url);
      await api.presentation();
      final ar = await api.books('رِوَايَات', byCategory: true);
      final en = await api.books('Novels', byCategory: true);
      expect(ar.map((b) => b['id']), en.map((b) => b['id']));
      expect(ar.length, 5);
      final chosen = ar.where((b) => b['quantity'] >= 2).take(2).toList();
      expect(chosen.length, 2);
      final id = chosen.first['id'] as int;
      final before = chosen.first['quantity'] as int;
      await api.favorite(id, true);
      await api.updateProfile({
        'name': 'Smoke reader',
        'address': 'Demo address',
      });
      for (final book in chosen) {
        await api.updateCart(
          book['id'],
          1,
          DateTime.now()
              .add(Duration(days: 10 + (book['id'] as int)))
              .toIso8601String()
              .substring(0, 10),
        );
      }
      final rows = await api.cart();
      expect(rows.length, 2);
      final lines = [
        for (final line in rows)
          <String, dynamic>{
            'book_id': line['book_id'],
            'unit_price': line['book']['price'],
            'quantity': line['quantity'],
            'return_date': line['return_date'],
          },
      ];
      final oid = (await api.checkout(lines, 'Demo address')).single;
      final temp = Platform.environment['RUNNER_TEMP'];
      if (temp != null) {
        await File('$temp/waraq-loan-id').writeAsString(oid.toString());
      }
      expect(await api.cart(), isEmpty);
      await expectLater(
        api.setOrderStatus(oid, 'received'),
        throwsA(isA<ApiFailure>().having((e) => e.status, 'code', 403)),
      );
      await expectLater(
        api.setPaymentStatus(oid, true),
        throwsA(isA<ApiFailure>().having((e) => e.status, 'code', 403)),
      );
      final path = 'orders/$oid';
      for (final s in ['preparing', 'sent', 'sent', 'received']) {
        await send('PATCH', '$path/status', {'status': s});
      }
      await send('PATCH', '$path/payment-status', {'payment_status': 'paid'});
      final order = (await api.orders()).firstWhere((o) => o['id'] == oid);
      expect(order['payment_status'], 'paid');
      expect(order['status'], 'received');
      expect((await api.book(id))['quantity'], before - 1);
      for (final line in order['items']) {
        final item = line['id'];
        await send('POST', '$path/items/$item/return');
        await send('POST', '$path/items/$item/return');
      }
      expect((await api.book(id))['quantity'], before);
      await api.logout();
      final again = LendingApi(url);
      await again.presentation();
      expect(again.profile['name'], 'Smoke reader');
      expect((await again.favorites()).single['id'], id);
      expect((await again.notices())['unread'], greaterThan(0));
      await again.logout();
    },
  );
}
