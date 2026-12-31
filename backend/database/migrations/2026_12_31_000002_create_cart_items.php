<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('cart_items', function (Blueprint $table) {
            $table->foreignId('user_id')->constrained()->cascadeOnDelete();
            $table->foreignId('book_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('quantity');
            $table->date('return_date');
            $table->timestamps();
            $table->primary(['user_id', 'book_id']);
        });
        Schema::table('order_items', function (Blueprint $table) {
            $table->decimal('unit_price', 10, 2)->nullable();
        });
        // Keep pre-existing categories and any titles linked to them intact.
        foreach (['Novels', 'History', 'Science', 'Technology', 'Philosophy', 'Poetry', 'Biography', 'Children', 'Arts', 'Business'] as $name) {
            if (!DB::table('categories')->whereRaw('LOWER(name) = ?', [strtolower($name)])->exists()) {
                DB::table('categories')->insert(['name' => $name, 'created_at' => now(), 'updated_at' => now()]);
            }
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('cart_items');
        Schema::table('order_items', fn (Blueprint $table) => $table->dropColumn('unit_price'));
        // Categories are shared and may now be in use.
    }
};
