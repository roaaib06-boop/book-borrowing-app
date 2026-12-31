<?php

namespace Database\Seeders;

use App\Models\User;
use App\Services\StarterCatalog;
use Illuminate\Database\Seeder;
use Illuminate\Support\Str;

class ShowcaseSeeder extends Seeder
{
    // [SHOWCASE] Example titles, stock and lending fees for the laptop presentation.
    public function run(): void
    {
        if (!app()->environment('testing') && (!config('app.showcase') || \Illuminate\Support\Facades\DB::connection()->getDatabaseName() !== database_path('showcase.sqlite'))) {
            throw new \LogicException('The showcase is intended for a local database only.');
        }
        $library = User::firstOrCreate(['phone' => 'showcase-library'], [
            'role' => 'owner', 'name' => 'مكتبة وَرَق', 'password' => Str::random(48),
        ]);
        $reader = User::firstOrCreate(['phone' => 'showcase-reader'], [
            'role' => 'borrower', 'name' => 'قارئ تجريبي', 'password' => Str::random(48),
        ]);
        foreach ([$library, $reader] as $account) {
            if ($account->wasRecentlyCreated) {
                $account->needs_password = true;
                $account->save();
            }
        }
        app(StarterCatalog::class)->addTo($library);
        if ($reader->wasRecentlyCreated) {
            foreach (['pending', 'preparing', 'sent', 'received'] as $index => $status) {
                $book = $library->books()->orderBy('id')->skip($index)->firstOrFail();
                $order = $reader->orders()->create(['delivery_address' => 'دمشق · عنوان تجريبي',
                    'payment_info' => 'cash', 'payment_status' => $index > 1 ? 'paid' : 'unpaid',
                    'status' => $status, 'inventory_deducted' => $index > 1]);
                $order->items()->create(['book_id' => $book->id, 'quantity' => 1,
                    'unit_price' => $book->price, 'return_date' => today()->addDays(8 + $index)]);
                if ($index > 1) $book->decrement('quantity');
            }
        }
    }
}
