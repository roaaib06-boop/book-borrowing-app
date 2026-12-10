import 'package:flutter/material.dart';

import 'connected_library.dart';
import 'lending_api.dart';
import 'library_home.dart';
import 'orders/create_order_screen.dart';
import 'orders/orders_screens.dart';
import 'orders/sample_orders.dart';

final _libraryTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xff176759),
    surface: const Color(0xfff6f8f6),
  ),
  appBarTheme: const AppBarTheme(centerTitle: false, scrolledUnderElevation: 0),
  cardTheme: const CardThemeData(elevation: 0),
  inputDecorationTheme: InputDecorationThemeData(
    filled: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

// [STARTUP] BOOK_LENDING_API_URL selects the Laravel app or the local demo.
class _MainAppState extends State<MainApp> {
  final _orders = DemoOrderStore();
  static const _apiUrl = String.fromEnvironment('BOOK_LENDING_API_URL');
  late final LendingApi? _api = _apiUrl.isEmpty
      ? null
      : LendingApi(Uri.parse(_apiUrl));

  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: _libraryTheme,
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
