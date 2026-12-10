# Laravel order update

Copy the contents of this folder's app and database directories into the matching directories of the existing Laravel backend. Review the model and controller changes against any local changes before applying them. Run `php artisan migrate` before using the updated Flutter build.

Existing orders from the previous Laravel implementation are marked as having already deducted inventory, because that version deducted on order creation. New orders deduct inventory once, when marked sent. The library owner updates the order status, including marking it received. The borrower tracks the status. Flutter currently sends cash for payment on delivery.
