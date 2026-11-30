import 'package:flutter/material.dart';

import 'connected_library.dart';
import 'lending_api.dart';
import 'library_home.dart';
import 'orders/create_order_screen.dart';
import 'orders/orders_screens.dart';
import 'orders/sample_orders.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  final _orders = DemoOrderStore();
  static const _apiUrl = String.fromEnvironment('BOOK_LENDING_API_URL');
  late final LendingApi? _api = _apiUrl.isEmpty
      ? null
      : LendingApi(Uri.parse(_apiUrl));

  @override
  Widget build(BuildContext context) => MaterialApp(
    home: _api != null
        ? ConnectedLibrary(api: _api)
        : LibraryHome(
            ownerOrdersPage: (_) => OwnerOrdersScreen(store: _orders),
            ordersPage: (_, catalog) => MyOrdersScreen(
              source: _orders,
              confirmReceipt: _orders.confirmReceipt,
              createOrderPage: (_) =>
                  CreateOrderScreen(submit: _orders.submit, catalog: catalog),
            ),
          ),
  );
}
