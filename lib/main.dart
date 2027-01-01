import 'package:flutter_localizations/flutter_localizations.dart';

import 'language.dart';

import 'package:flutter/material.dart';

import 'connected_library.dart';
import 'lending_api.dart';
import 'library_home.dart';
import 'orders/create_order_screen.dart';
import 'orders/orders_screens.dart';
import 'orders/sample_orders.dart';

import 'library_style.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key, this.demo = false});
  final bool demo;

  @override
  State<MainApp> createState() => _MainAppState();
}

// [STARTUP] The app uses Laravel by default. Only explicit test fixtures use demo mode.
class _MainAppState extends State<MainApp> {
  final _orders = DemoOrderStore();
  static const _apiUrl = String.fromEnvironment(
    'BOOK_LENDING_API_URL',
    defaultValue: 'http://10.0.2.2:8137',
  );
  late final LendingApi? _api = widget.demo
      ? null
      : LendingApi(Uri.parse(_apiUrl));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([english, nightMode]),
    builder: (context, child) => MaterialApp(
      themeMode: nightMode.value ? ThemeMode.dark : ThemeMode.light,
      darkTheme: ThemeData(
        fontFamily: 'Tajawal',
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xffe6b778),
          brightness: Brightness.dark,
          surface: const Color(0xff2e2221),
        ),
      ),
      debugShowCheckedModeBanner: false,
      locale: _api == null
          ? const Locale('en')
          : Locale(english.value ? 'en' : 'ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: libraryTheme,
      home: _api != null
          ? ConnectedLibrary(api: _api)
          : LibraryHome(
              ownerOrdersPage: (_) => OwnerOrdersScreen(store: _orders),
              ordersPage: (_, catalog) => MyOrdersScreen(
                source: _orders,
                createOrderPage: (_) =>
                    CreateOrderScreen(submit: _orders.submit, catalog: catalog),
              ),
            ),
    ),
  );
}
