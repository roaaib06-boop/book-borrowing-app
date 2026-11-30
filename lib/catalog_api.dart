import 'dart:convert';
import 'dart:io';

typedef CatalogBook = ({
  String title,
  String category,
  String author,
  int quantity,
  double price,
  String description,
});

Future<List<CatalogBook>> fetchAvailableBooks(Uri baseUrl) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final endpoint = baseUrl.resolve('/api/books');
    final request = await client.getUrl(endpoint);
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 8));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('Catalog HTTP ${response.statusCode}', uri: endpoint);
    }
    final payload = await utf8.decoder
        .bind(response)
        .join()
        .timeout(const Duration(seconds: 8));
    final data = jsonDecode(payload) as Map<String, dynamic>;
    return [
      for (final book in data['books'] as List<dynamic>)
        (
          title: book['title'] as String,
          category: book['category']['name'] as String,
          author: book['author'] as String,
          quantity: book['quantity'] as int,
          price: double.parse(book['price'].toString()),
          description: book['description'] as String? ?? '',
        ),
    ];
  } finally {
    client.close(force: true);
  }
}
