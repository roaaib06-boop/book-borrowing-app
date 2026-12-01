<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->string('delivery_address', 500)->nullable();
            $table->text('payment_info')->nullable();
            $table->boolean('inventory_deducted')->default(false);
        });

        // Orders created by the previous API had already deducted inventory.
        DB::table('orders')->update(['inventory_deducted' => true]);
    }

    public function down(): void
    {
        Schema::table('orders', function (Blueprint $table) {
            $table->dropColumn(['delivery_address', 'payment_info', 'inventory_deducted']);
        });
    }
};
