<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('users', function (Blueprint $table) {
            $table->timestamp('phone_verified_at')->nullable();
            $table->boolean('needs_password')->default(false);
        });

        // Older codes were stored in plaintext. Never accept them after the upgrade.
        DB::table('otps')->update(['used' => true, 'otp' => '']);
        Schema::table('otps', function (Blueprint $table) {
            $table->string('otp', 255)->change();
            $table->string('reader_name')->nullable();
            $table->string('reader_password')->nullable();
        });
    }

    public function down(): void
    {
        DB::table('otps')->update(['used' => true, 'otp' => '']);
        Schema::table('otps', function (Blueprint $table) {
            $table->dropColumn(['reader_name', 'reader_password']);
            $table->string('otp', 10)->change();
        });
        Schema::table('users', fn (Blueprint $table) => $table->dropColumn(['phone_verified_at', 'needs_password']));
    }
};
