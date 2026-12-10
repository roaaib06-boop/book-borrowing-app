# Book lending project

Flutter is at the repository root. The Laravel source is in `backend/`. The Postman collection is in `docs/`.

From `backend/`, run `composer install`, copy `.env.example` to `.env`, run `php artisan key:generate`, create an empty `database/database.sqlite`, and run `php artisan migrate` followed by `php artisan serve`. The project defaults to SQLite.

For a local SQLite demo without SMS, set `LENDING_LOCAL_OTP_PHONES` to a comma-separated list of fictional demo numbers and `LENDING_LOCAL_OTP_CODE` to a five-digit code in your private `.env`. Register the demo users with the borrower and owner roles through `POST /api/auth/register`. For SMS, set `LENDING_SMS_URL` and `LENDING_SMS_KEY` in your private `.env`.

Import the collection into Postman. Set its URL, demo input variables and the relevant token returned by OTP verification in your private local values. Use today's date or a later date for `return_date`. Configure Flutter with `--dart-define=BOOK_LENDING_API_URL=http://127.0.0.1:8000` when testing over an Android USB reverse tunnel.

## Find features during the presentation

Use VS Code global search (Ctrl+Shift+F) with one of these tags.

| Tag | Flutter entry point | Laravel entry point |
| --- | --- | --- |
| [AUTH] | lib/connected/account_screen.dart | app/Services/OtpService.php |
| [BOOKS] | lib/connected/catalog_screen.dart and manage_books_screen.dart | app/Http/Controllers/Api/BookController.php |
| [ORDERS] | lib/orders/create_order_screen.dart and connected_orders_source.dart | app/Http/Controllers/Api/OrderController.php |
| [PAYMENT], [RECEIPT], [STOCK] | lib/orders/orders_screens.dart | app/Http/Controllers/Api/OrderController.php |
